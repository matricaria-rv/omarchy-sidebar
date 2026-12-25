#!/usr/bin/env python3
"""Opt-in live test: isolated files, no installation, bindings or service changes."""
import copy
import argparse
import json
import logging
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
from unittest.mock import patch
import backend
import runtime

PROJECT = Path(__file__).resolve().parents[1]


def query(name):
    return json.loads(subprocess.check_output(['hyprctl', '-j', name], text=True, timeout=3))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--screenshots',type=Path)
    args=parser.parse_args()
    version = query('version')['version']
    monitors = query('monitors')
    before_reserved = {m['name']: m['reserved'] for m in monitors}
    print('WAYLAND_OUTPUTS '+json.dumps([dict(width=m['width'],height=m['height'],scale=m['scale'],transform=m.get('transform',0)) for m in monitors]),flush=True)
    previous = query('activewindow').get('address', '')
    with tempfile.TemporaryDirectory(prefix='sidebar-wayland-') as temporary:
        root = Path(temporary)
        for name in ('qml', 'scripts'):
            shutil.copytree(PROJECT/name, root/name, ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
        shell = root/'qml/shell.qml'
        source = shell.read_text().replace('org.omarchy.Sidebar', 'org.omarchy.Sidebar.ReleaseProbe', 1)
        source = source.replace('    Variants {', '    Variants {\n        id:livePanels', 1)
        source = source.replace('import QtQuick\n', 'import QtQuick\nimport QtTest\n', 1)
        source = source.rstrip()[:-1] + '''
    TestCase { id: nativeKeys; when: false }
    function probeFind(item,name) { if(item.objectName===name)return item;for(const child of(item.children||[])){const result=probeFind(child,name);if(result)return result;}return null; }
    IpcHandler {
        target: "release-probe"
        function snapshot(): string { return JSON.stringify({side:app.appearance.side,language:I18n.effectiveLanguage,selected:app.selected,ready:app.ready,mode:app.mode}); }
        function keys(): string { app.selected=0;nativeKeys.keyClick(Qt.Key_D,Qt.NoModifier,1);const moved=app.selected;nativeKeys.keyClick(Qt.Key_A,Qt.NoModifier,1);return JSON.stringify({moved:moved,back:app.selected}); }
        function prepareCapture(): void {settingsWindow.selectCell(0);}
        function captureSettings(): string {
            const target=app.probeFind(settingsWindow.contentItem,"settingsSurface");
            target.grabToImage(result=>result.saveToFile(Quickshell.env("SIDEBAR_PROBE_IMAGES")+"/settings-"+I18n.effectiveLanguage+".png"));
            return JSON.stringify({editor:app.probeFind(target,"itemEditor").width,pane:app.probeFind(target,"propertiesScroll").availableWidth});
        }
        function capturePanel(): void {
            for(const panel of livePanels.instances) if(panel.screen.name===app.activeScreen) {
                const target=app.probeFind(panel.contentItem,"sidebarSurface");
                target.grabToImage(result=>result.saveToFile(Quickshell.env("SIDEBAR_PROBE_IMAGES")+"/panel.png"));
            }
        }
        function closeSettings(): void { settingsWindow.visible=false; }
    }
}
'''
        shell.write_text(source)
        fixture = copy.deepcopy(backend.DEFAULT)
        palette=backend.theme()
        fixture['appearance'].update(rows=6,cellSize=64,side='right',autoTheme=False,background=palette['background'],foreground=palette['foreground'],accent=palette['accent'])
        fixture['behavior'].update(language='en',blockFullscreen=False)
        icon = next((str(p) for p in [Path('/usr/share/icons/breeze-dark/places/48/folder.svg'),Path('/usr/share/icons/Adwaita/scalable/places/folder-symbolic.svg')] if p.exists()), str(PROJECT/'tests/fixtures/icon.svg'))
        fixture['pages'][0].update(name='Sample page',items=[dict(kind='folder',name='Documents',path='/tmp',icon='folder',customIcon=icon,row=0,column=0),dict(kind='folder',name='Projects',path='/tmp',icon='folder',customIcon=icon,row=0,column=2)],separators=[dict(kind='separator',id='heading',position=2,displayMode='lineText',text='PROJECTS',autoColor=True,length=100,opacity=0.4)])
        config_path = root/'config/omarchy-sidebar/config.json'
        config_path.parent.mkdir(parents=True)
        def save_fixture():
            backend.atomic(config_path,json.dumps(fixture))
        save_fixture()
        env = dict(os.environ,XDG_CONFIG_HOME=str(root/'config'),XDG_STATE_HOME=str(root/'state'),QT_QPA_PLATFORM='wayland')
        env.pop('QT_SCALE_FACTOR',None)
        if args.screenshots:
            args.screenshots.mkdir(parents=True,exist_ok=True)
            env['SIDEBAR_PROBE_IMAGES']=str(args.screenshots.resolve())
        with (root/'native.log').open('w+') as log:
            process = subprocess.Popen(['qs','-n','-p',str(root/'qml')],env=env,stdout=log,stderr=log,start_new_session=True)
            def ipc(target, action):
                result = subprocess.run(['qs','-p',str(root/'qml'),'ipc','call',target,action],env=env,capture_output=True,text=True,timeout=4,check=True)
                return json.loads(result.stdout) if result.stdout.strip() else None
            def wait_for(predicate):
                deadline=time.monotonic()+7
                while time.monotonic()<deadline:
                    if process.poll() is not None:
                        raise RuntimeError('Test shell exited unexpectedly')
                    try:
                        result=ipc('release-probe','snapshot')
                        if predicate(result):return result
                    except (subprocess.SubprocessError,ValueError):pass
                    time.sleep(0.1)
                raise RuntimeError('Native shell did not reach expected state')
            try:
                wait_for(lambda s:s['ready'])
                for side in ('right','left','top','bottom'):
                    fixture['appearance']['side']=side;save_fixture()
                    wait_for(lambda s:s['side']==side)
                    ipc('sidebar','toggle');wait_for(lambda s:s['mode']=='open');time.sleep(0.25)
                    layers=query('layers')
                    own=[]
                    for monitor,data in layers.items():
                        own += [(monitor,item) for entries in data['levels'].values() for item in entries if item.get('pid')==process.pid and item.get('namespace')=='omarchy-sidebar']
                    assert own, 'Native layer surface missing'
                    assert {m['name']:m['reserved'] for m in query('monitors')}==before_reserved, 'Sidebar reserved extra screen space'
                    for name,layer in own:
                        monitor=next(m for m in monitors if m['name']==name)
                        logical_w=monitor['width']/monitor['scale'];logical_h=monitor['height']/monitor['scale']
                        if monitor.get('transform',0)%2:logical_w,logical_h=logical_h,logical_w
                        left,top,right,bottom=monitor['reserved']
                        assert layer['x']>=monitor['x']+left and layer['y']>=monitor['y']+top, 'Layer overlapped reserved start'
                        assert layer['x']+layer['w']<=monitor['x']+logical_w-right+1 and layer['y']+layer['h']<=monitor['y']+logical_h-bottom+1, 'Layer exceeded available monitor area'
                    keys=ipc('release-probe','keys');assert keys==dict(moved=1,back=0),keys
                    if args.screenshots and side=='right':
                        ipc('release-probe','capturePanel');time.sleep(0.3)
                    ipc('sidebar','hide')
                    print('WAYLAND_EDGE_OK '+side,flush=True)
                for language in ('en','uk','en'):
                    ipc('release-probe','closeSettings')
                    fixture['behavior']['language']=language;save_fixture();wait_for(lambda s:s['language']==language)
                    response=ipc('sidebar','settings');assert response['visible']
                    null_logger=logging.getLogger('sidebar-release-probe');null_logger.addHandler(logging.NullHandler())
                    with patch.object(runtime,'metadata',return_value={'quickshellPid':process.pid}),patch.object(runtime,'lock_held',return_value=True),patch.object(runtime,'logger',return_value=null_logger):
                        runtime.focus_settings('isolated-release-test',using_lua=response['usingLua'])
                    assert query('activewindow')['pid']==process.pid
                    if args.screenshots:
                        ipc('release-probe','prepareCapture');time.sleep(0.2);bounds=ipc('release-probe','captureSettings');assert bounds['editor']<=bounds['pane']+1,bounds;time.sleep(0.3)
                    print('WAYLAND_SETTINGS_FOCUS_OK '+language,flush=True)
                ipc('release-probe','closeSettings')
                log.flush();log.seek(0)
                assert not re.search(r'TypeError|ReferenceError|Binding loop|Cannot assign|Unable to assign',log.read()), 'QML runtime warnings found'
                if args.screenshots:
                    for name in ('panel.png','settings-en.png','settings-uk.png'):
                        assert (args.screenshots/name).stat().st_size>1000, 'Missing screenshot '+name
                print('WAYLAND_SMOKE_OK Hyprland '+version,flush=True)
            except Exception:
                log.flush();log.seek(0);print(log.read()[-14000:],file=sys.stderr)
                raise
            finally:
                process.terminate()
                try:process.wait(timeout=4)
                except subprocess.TimeoutExpired:process.kill();process.wait(timeout=2)
                if re.fullmatch(r'0x[0-9a-fA-F]+',previous):
                    command=['hyprctl','dispatch',f'hl.dsp.focus({{ window = "address:{previous}" }})']
                    subprocess.run(command,capture_output=True,timeout=3)


if __name__=='__main__':
    main()
