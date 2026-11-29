"""On-demand diagnostics with allowlisted fields and bounded, privacy-safe logs."""
import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys
import time

VERSION='0.5.0'
_folder_cache={}


def unavailable_folders(config,local_path):
    now=time.monotonic();result=[];seen=set()
    for page in config['pages']:
        for item in page['items']:
            if item['kind']!='folder': continue
            path=str(local_path(item['path']));seen.add(path)
            stamp,available=_folder_cache.get(path,(0,False))
            if now-stamp>30:
                try: available=Path(path).is_dir() and os.access(path,os.R_OK|os.X_OK)
                except OSError: available=False
                _folder_cache[path]=(now,available)
            if not available: result.append(item['path'])
    for path in list(_folder_cache):
        if path not in seen: del _folder_cache[path]
    return result


def state_root(): return Path(os.environ.get('XDG_STATE_HOME',str(Path.home()/'.local/state')))/'omarchy-sidebar'


def safe_log(lines=200):
    path=state_root()/'runtime.log'
    try:
        with path.open('rb') as stream:
            stream.seek(0,2);stream.seek(max(0,stream.tell()-128*1024))
            text=stream.read(128*1024).decode('utf-8',errors='replace')
    except OSError: return []
    result=[]
    # Logs may contain arbitrary shell commands and application stderr. Only known
    # event names and numeric/hex technical fields are admitted to GUI/export.
    events=('launch accepted','launch completed','backend started','backend exited','backend recovery',
            'sidebar mode=hidden','sidebar mode=keyboard','sidebar mode=mouse','window focus requested',
            'window focus confirmed','settings show requested','settings show result','ipc request=',
            'ipc result request=','backend request action=','sidebar active errors cleared','background launch requested',
            'supervisor','Quickshell exited','test error')
    for line in text.splitlines()[-max(1,min(500,lines)):]:
        line=re.split(r"\b(?:command|stderr|stdout)=",line,maxsplit=1)[0]
        level=next((name for name in ('ERROR','WARN','WARNING','INFO','DEBUG') if re.search(r'\b'+name+r'\b',line[:150])), 'INFO')
        level='WARN' if level=='WARNING' else level
        stamp=re.match(r'^\d{4}-\d\d-\d\d [\d:,\. ]{8,18}',line)
        event=next((event for event in events if event in line),'довільний текст приховано')
        fields=[]
        for key in ('pid','returncode','code','status','recovery','address'):
            match=re.search(r'\b'+key+r'=((?:0x)?[0-9a-f]+)\b',line)
            if match: fields.append(key+'='+match[1])
        result.append(dict(level=level,text=(stamp[0] if stamp else '')+level+' '+event+(' '+' '.join(fields) if fields else '')))
    return result


def command_output(command):
    try:
        proc=subprocess.run(command,capture_output=True,text=True,timeout=2)
        if proc.returncode: return 'недоступно'
        # Version reporting only: no environment, arbitrary stderr or build flags.
        match=re.search(r'\d+\.\d+(?:\.\d+)?(?:[-+._a-zA-Z0-9]*)?',proc.stdout[:4096])
        return match[0][:80] if match else 'невідомо'
    except (OSError,subprocess.SubprocessError): return 'недоступно'


def report(backend):
    config_state='готова'
    try: config=backend.load()
    except (OSError,ValueError): config=dict(behavior=dict(toggleKey='невідомо',settingsKey='невідомо'));config_state='конфігурація недоступна або некоректна'
    palette=backend.theme();state=state_root()
    runtime_dir=Path(os.environ.get('XDG_RUNTIME_DIR',str(state)))/'omarchy-sidebar'
    try:
        with (runtime_dir/'instance.json').open() as stream: instance=json.loads(stream.read(65536))
        if not isinstance(instance,dict): instance={}
    except (OSError,ValueError): instance={}
    started=instance.get('started');uptime=max(0,int(time.time()-started)) if type(started) in (int,float) and math.isfinite(started) else None
    service='невідомо'
    try:
        proc=subprocess.run(['systemctl','--user','show','omarchy-sidebar.service','--property=ActiveState','--value'],capture_output=True,text=True,timeout=2)
        if proc.returncode==0 and proc.stdout.strip() in ('active','inactive','failed','activating','deactivating'): service=proc.stdout.strip()
    except (OSError,subprocess.SubprocessError): pass
    integration='не встановлено'
    if (backend.ROOT/'installed').exists():
        try:
            bindings=backend.read_bindings();backend.check_conflicts(config,bindings)
            owners=backend.verified_lua_bindings(bindings)
            present=all(any(backend.binding_chord(binding)==backend.shortcut_chord(config['behavior'][key]) and
                            backend.owned_binding(binding,owners) and (binding.get('dispatcher')=='__lua' or backend.owned_command_action(binding.get('arg',''))==action)
                            for binding in bindings) for key,action in (('toggleKey','toggle'),('settingsKey','settings')))
            integration='керована live-пара присутня; фізичні клавіші потребують ручного тесту' if present else 'керовані файли встановлено, але активної пари прив’язок немає'
        except (OSError,ValueError,RuntimeError,subprocess.SubprocessError): integration='перевірка прив’язок недоступна або є конфлікт'
    return dict(version=VERSION,configState=config_state,quickshell=command_output(['qs','--version']),python=sys.version.split()[0],
                hyprland=command_output(['hyprctl','version']),backendPid=os.getpid(),service=service,uptimeSeconds=uptime,
                integration=integration,toggleKey=config['behavior']['toggleKey'],settingsKey=config['behavior']['settingsKey'],
                themeSource=palette.get('source',''),background=palette['background'],foreground=palette['foreground'],accent=palette['accent'],
                logs=safe_log(),logPolicy='Лише відомі події й числові поля; довільний текст, команди та stderr приховані.')


def export_log(path,backend):
    # Export exactly the privacy-safe GUI log, never raw runtime.log.
    content='\n'.join(entry['text'] for entry in safe_log(500))+'\n'
    from backup_archive import destination
    backend.atomic(destination(path,backend),content)
