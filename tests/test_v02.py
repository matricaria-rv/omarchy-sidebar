import copy
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

import test_backend as baseline
b = baseline.b
PROJECT = Path(__file__).parents[1]
spec = importlib.util.spec_from_file_location('sidebar_runtime', PROJECT/'scripts/runtime.py')
runtime = importlib.util.module_from_spec(spec); spec.loader.exec_module(runtime)


class V02Tests(unittest.TestCase):
    setUp = baseline.BackendTests.setUp

    def test_theme_reads_state_location_and_user_bar_overrides(self):
        theme = Path(os.environ['XDG_STATE_HOME'])/'omarchy/current/theme'
        theme.mkdir(parents=True)
        (theme/'colors.toml').write_text('background="#112233"\nforeground="#aabbcc"\naccent="#123456"\n')
        (theme/'shell.toml').write_text('[bar]\nbackground-alpha=0.8\n')
        (self.config/'omarchy').mkdir(parents=True)
        (self.config/'omarchy/shell.toml').write_text('[bar]\nbackground="#223344"\nbackground-alpha=0.7\n')
        result = b.theme()
        self.assertEqual(result['background'], '#223344')
        self.assertEqual(result['opacity'], 0.7)
        self.assertEqual(result['borderWidth'], 0)
        self.assertEqual(result['radius'], 0)
        self.assertIn(str(theme), result['source'])

    def test_waybar_import_alias_and_rgba_style(self):
        css=self.config/'waybar/style.css'; css.parent.mkdir(parents=True)
        (css.parent/'theme.css').write_text('@define-color background #112233;\n@define-color fg #aabbcc;\n')
        css.write_text('@import "theme.css";\n* { border: none; border-radius: 0; }\nwindow#waybar { background: rgba(17, 34, 51, 0.8); color: @fg; border: 2px solid @fg; border-radius: 4px; opacity: 0.5; }')
        result = b.theme()
        self.assertEqual(result['background'], '#112233')
        self.assertEqual(result['foreground'], '#aabbcc')
        self.assertEqual(result['opacity'], 0.4)
        self.assertEqual(result['borderWidth'], 2)
        self.assertEqual(result['borderColor'], '#aabbcc')
        self.assertEqual(result['radius'], 4)

    def test_css_import_cycle_is_bounded(self):
        css=self.config/'waybar/style.css'; css.parent.mkdir(parents=True)
        css.write_text('@import "style.css"; window#waybar { background: #123456; }')
        self.assertEqual(b.theme()['background'], '#123456')

    def test_own_legacy_wrappers_are_recognized_without_accepting_other_commands(self):
        home=Path(self.temp.name)
        launcher=home/'.local/bin/omarchy-sidebar'; target=home/'.local/share/omarchy-sidebar/scripts/omarchy-sidebar'
        launcher.parent.mkdir(parents=True); target.parent.mkdir(parents=True); target.touch(); target.chmod(0o755); launcher.symlink_to(target)
        with patch.dict(os.environ, HOME=str(home), PATH=str(launcher.parent)+os.pathsep+os.environ['PATH']):
            for command in (f'{launcher} toggle', f'uwsm-app -- {launcher} settings', f'uwsm app -- {target} toggle', f'/usr/bin/uwsm-app -s app-graphical.slice -- {launcher} toggle', '$HOME/.local/bin/omarchy-sidebar settings', 'omarchy-sidebar toggle', f'/bin/sh -c "exec {launcher} toggle"'):
                self.assertTrue(b.owned_binding(dict(dispatcher='exec',arg=command)), command)
            for command in ('echo omarchy-sidebar toggle', f'{launcher} toggle && other', '/unrelated/omarchy-sidebar toggle'):
                self.assertFalse(b.owned_binding(dict(dispatcher='exec',arg=command)), command)
            self.assertFalse(b.owned_binding(dict(dispatcher='workspace',arg='23')))

    def test_old_preferences_and_pins_survive_style_extension(self):
        old=copy.deepcopy(b.DEFAULT); old['appearance'].pop('followBarStyle')
        old['appearance'].update(opacity=0.6,radius=24,spacing=4)
        old['behavior'].update(toggleKey='SUPER + ALT + Z',settingsKey='SUPER + ALT + SHIFT + Z')
        old['pages'][0]['items']=[dict(row=4,column=1,kind='command',name='kept',command='true')]
        upgraded=b.validate(old)
        self.assertEqual(upgraded['pages'],old['pages'])
        self.assertEqual(upgraded['behavior'],old['behavior'])
        for key in ('opacity','radius','spacing'):
            self.assertEqual(upgraded['appearance'][key],old['appearance'][key])
        self.assertTrue(upgraded['appearance']['followBarStyle'])

    def test_user_service_has_no_shell_restart_loop_and_has_session_env(self):
        calls=[]
        def run(command, **kwargs):
            calls.append(command)
            return subprocess.CompletedProcess(command,0,'','')
        with patch('builtins.print'), patch.object(runtime,'STATE',Path(self.temp.name)/'state'), patch.object(runtime,'logger') as log, patch.object(runtime,'systemd_available',return_value=True), patch.object(runtime,'lock_held',side_effect=[False,True]), patch.object(runtime,'metadata',return_value={'quickshellPid':123}), patch.object(runtime.subprocess,'run',side_effect=run):
            self.assertEqual(runtime.start(),0)
        service=next(c for c in calls if c[0]=='systemd-run')
        self.assertIn('--property=Restart=no',service)
        self.assertIn('--property=PartOf=graphical-session.target',service)
        self.assertIn('--property=KillMode=control-group',service)
        self.assertTrue(any(v.startswith('--setenv=PATH=') for v in service))

    def make_supervisor(self, exit_code=None):
        root=Path(self.temp.name)/'app'
        (root/'scripts').mkdir(parents=True)
        shutil.copy2(PROJECT/'scripts/runtime.py', root/'scripts/runtime.py')
        shutil.copy2(PROJECT/'scripts/localization.py', root/'scripts/localization.py')
        fake=Path(self.temp.name)/'bin';fake.mkdir()
        qs=fake/'qs'
        if exit_code is None:
            code='import time\nprint("fake shell ready",flush=True)\ntime.sleep(20)\n'
        else:
            code=f'import sys\nprint("simulated shell failure",flush=True)\nsys.exit({exit_code})\n'
        qs.write_text('#!/usr/bin/python3\n'+code);qs.chmod(0o755)
        env=dict(os.environ, HOME=self.temp.name,XDG_RUNTIME_DIR=self.temp.name+'/run',XDG_STATE_HOME=self.temp.name+'/state',PATH=str(fake)+os.pathsep+os.environ['PATH'])
        return root,env

    def wait_metadata(self, env):
        path=Path(env['XDG_RUNTIME_DIR'])/'omarchy-sidebar/instance.json'
        deadline=time.monotonic()+4
        while time.monotonic()<deadline:
            if path.exists():
                data=json.loads(path.read_text())
                if data.get('quickshellPid') and not data.get('finished'):return data
            time.sleep(0.02)
        self.fail('supervisor failed to create metadata')

    def test_supervisor_logs_exit_reason_without_shell_restart(self):
        root,env=self.make_supervisor(exit_code=23)
        result=subprocess.run([sys.executable,str(root/'scripts/runtime.py'),'supervise'],env=env,capture_output=True,text=True,timeout=5)
        self.assertEqual(result.returncode,23,result.stderr)
        log=(Path(env['XDG_STATE_HOME'])/'omarchy-sidebar/runtime.log').read_text()
        self.assertIn('simulated shell failure',log)
        self.assertIn('returncode=23',log)
        self.assertEqual(log.count('launch version='),1)

    def test_supervisor_deduplicates_and_stop_is_targeted(self):
        root,env=self.make_supervisor()
        first=subprocess.Popen([sys.executable,str(root/'scripts/runtime.py'),'foreground'],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
        try:
            entry=self.wait_metadata(env)
            duplicate=subprocess.run([sys.executable,str(root/'scripts/runtime.py'),'supervise'],env=env,capture_output=True,text=True,timeout=3)
            self.assertEqual(duplicate.returncode,0,duplicate.stderr)
            self.assertEqual(json.loads((Path(env['XDG_RUNTIME_DIR'])/'omarchy-sidebar/instance.json').read_text())['pid'],entry['pid'])
            stopped=subprocess.run([sys.executable,str(root/'scripts/runtime.py'),'stop'],env=env,capture_output=True,text=True,timeout=8)
            self.assertEqual(stopped.returncode,0,stopped.stderr)
            self.assertEqual(first.wait(timeout=3),0)
            log=(Path(env['XDG_STATE_HOME'])/'omarchy-sidebar/runtime.log').read_text()
            self.assertIn('requested=True',log)
        finally:
            if first.poll() is None:first.terminate();first.wait(timeout=8)
            first.communicate()

    def test_detached_start_survives_launcher_and_restart_changes_pid(self):
        root,env=self.make_supervisor()
        command=[sys.executable,str(root/'scripts/runtime.py')]
        try:
            started=subprocess.run(command+['start','--detached'],env=env,capture_output=True,text=True,timeout=6)
            self.assertEqual(started.returncode,0,started.stderr)
            old=self.wait_metadata(env)
            os.kill(old['pid'],0)
            restarted=subprocess.run(command+['restart','--detached'],env=env,capture_output=True,text=True,timeout=10)
            self.assertEqual(restarted.returncode,0,restarted.stderr)
            new=self.wait_metadata(env)
            self.assertNotEqual(old['pid'],new['pid'])
            self.assertNotEqual(old['quickshellPid'],new['quickshellPid'])
        finally:
            subprocess.run(command+['stop'],env=env,capture_output=True,timeout=10)

    def test_running_supervisor_prevents_live_installation(self):
        import fcntl
        runtime_dir=Path(os.environ['XDG_RUNTIME_DIR'])/'omarchy-sidebar'
        runtime_dir.mkdir(parents=True)
        with (runtime_dir/'process.lock').open('a') as lock:
            fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
            env=dict(os.environ,HOME=self.temp.name,XDG_CONFIG_HOME=str(self.config))
            result=subprocess.run([str(PROJECT/'install.sh'),'--no-integrate'],env=env,capture_output=True,text=True)
        self.assertNotEqual(result.returncode,0)
        self.assertIn('stop before updating',result.stderr)
        self.assertFalse((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())

    def test_theme_malformed_bar_does_not_break_config_loading(self):
        path=self.config/'omarchy/current/theme';path.mkdir(parents=True)
        (path/'colors.toml').write_text('background="#112233"')
        (path/'shell.toml').write_text('bar="invalid"')
        self.assertEqual(b.handle(dict(action='load'))['theme']['background'],'#112233')

    def test_release_version_is_consistent(self):
        self.assertEqual((PROJECT/'VERSION').read_text().strip(),runtime.VERSION)

    def test_application_launch_escapes_sidebar_service_cgroup(self):
        with patch.dict(os.environ, OMARCHY_SIDEBAR_SERVICE='1'), patch.object(b.shutil,'which',return_value='/usr/bin/uwsm-app'):
            self.assertEqual(b.application_command(['gio','launch','app.desktop']),['uwsm-app','--','gio','launch','app.desktop'])
        with patch.dict(os.environ, OMARCHY_SIDEBAR_SERVICE='1'), patch.object(b.shutil,'which',return_value=None):
            command=b.application_command(['/bin/sh','-c','true'])
            self.assertEqual(command[:2],['systemd-run','--user'])
            self.assertIn('--service-type=exec',command)
            self.assertEqual(command[-4:],['--','/bin/sh','-c','true'])
        with patch.dict(os.environ, OMARCHY_SIDEBAR_SERVICE='0'):
            self.assertEqual(b.application_command(['gio','launch','app.desktop']),['gio','launch','app.desktop'])

    def test_custom_command_survives_backend_exit(self):
        script=Path(self.temp.name)/'launched.py'
        marker=Path(self.temp.name)/'application-alive'
        script.write_text('import time\nfrom pathlib import Path\ntime.sleep(0.1)\nPath('+repr(str(marker))+').write_text("alive")\n')
        request=dict(action='launch',config=dict(kind='command',command='python3 '+b.shlex.quote(str(script))))
        env=dict(os.environ,XDG_CONFIG_HOME=str(self.config),OMARCHY_SIDEBAR_SERVICE='0')
        result=subprocess.run([sys.executable,str(PROJECT/'scripts/backend.py')],input=json.dumps(request)+'\n',env=env,capture_output=True,text=True,timeout=3)
        self.assertEqual(result.returncode,0,result.stderr)
        deadline=time.monotonic()+2
        while not marker.exists() and time.monotonic()<deadline:time.sleep(0.02)
        self.assertTrue(marker.exists(),'custom application died with backend')

    def test_finished_custom_command_is_reaped(self):
        script=Path(self.temp.name)/'quick.py'; marker=Path(self.temp.name)/'child-pid'
        script.write_text('import os\nfrom pathlib import Path\nPath('+repr(str(marker))+').write_text(str(os.getpid()))\n')
        with patch.dict(os.environ,OMARCHY_SIDEBAR_SERVICE='0'):
            b.launch_command('python3 '+b.shlex.quote(str(script)))
        deadline=time.monotonic()+2
        pid=None
        while time.monotonic()<deadline:
            if marker.exists() and marker.read_text().strip():
                pid=int(marker.read_text());
                if not Path(f'/proc/{pid}').exists():break
            time.sleep(0.02)
        self.assertIsNotNone(pid)
        self.assertFalse(Path(f'/proc/{pid}').exists(),'finished application was left as a zombie')
