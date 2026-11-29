import copy
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import unittest
from unittest.mock import patch
import test_backend as baseline
b=baseline.b


class V04Tests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def test_child_survives_backend_exit_and_permission_failure_is_real(self):
        marker=Path(self.temp.name)/'survived'
        command=[sys.executable,'-c','import time; from pathlib import Path; time.sleep(0.4); Path('+repr(str(marker))+').write_text("ok")']
        source='import launching; launching.spawn('+repr(command)+',"detached","test")'
        subprocess.run([sys.executable,'-c',source],cwd=Path(b.__file__).parent,check=True,capture_output=True,timeout=2)
        deadline=time.monotonic()+3
        while not marker.exists() and time.monotonic()<deadline: time.sleep(0.02)
        self.assertTrue(marker.exists())
        executable=Path(self.temp.name)/'not-executable';executable.write_text('#!/bin/sh\nexit 0\n');executable.chmod(0o600)
        with self.assertRaises(PermissionError): b.launching.spawn([str(executable)],'denied',str(b.ROOT))

    def test_launch_longer_than_old_timeout_is_nonblocking_and_not_an_error(self):
        marker=Path(self.temp.name)/'finished'
        command=[sys.executable,'-c','import time; from pathlib import Path; time.sleep(10.3); Path('+repr(str(marker))+').write_text("ok")']
        before=time.monotonic()
        job=b.launching.spawn(command,'slow',str(b.ROOT))
        self.assertTrue(job);self.assertLess(time.monotonic()-before,1)
        for _ in range(3): self.assertEqual(b.handle(dict(action='load'))['events'],[])
        deadline=time.monotonic()+13
        while not marker.exists() and time.monotonic()<deadline: time.sleep(0.05)
        self.assertTrue(marker.exists())
        time.sleep(0.1)
        self.assertEqual(b.launching.drain(str(b.ROOT)),[])

    def test_confirmed_nonzero_and_missing_launcher_are_reported(self):
        with self.assertRaises(FileNotFoundError): b.launching.spawn(['/does/not/exist'],'bad',str(b.ROOT))
        b.launching.spawn(['/bin/sh','-c','echo permission-or-command-error >&2; exit 7'],'bad',str(b.ROOT))
        events=[];deadline=time.monotonic()+2
        while not events and time.monotonic()<deadline:
            events=b.launching.drain(str(b.ROOT));time.sleep(0.01)
        self.assertEqual(len(events),1);self.assertIn('кодом 7',events[0]['error']);self.assertIn('permission-or-command-error',events[0]['error'])
        self.assertEqual(b.launching.drain(str(b.ROOT)),[])

    def test_custom_invalid_command_is_confirmed_without_blocking_load(self):
        with patch.dict(os.environ,OMARCHY_SIDEBAR_SERVICE='0'):
            response=b.handle(dict(action='launch',config=dict(kind='command',command='sidebar-command-that-does-not-exist')))
        self.assertTrue(response['launchId'])
        events=response['events'];deadline=time.monotonic()+2
        while not events and time.monotonic()<deadline: events=b.handle(dict(action='load'))['events'];time.sleep(0.01)
        self.assertIn('127',events[0]['error'])

    def test_legacy_config_migration_keeps_data_and_backs_up_before_write(self):
        config=copy.deepcopy(b.DEFAULT)
        for key in ('side','lengthMode','lengthPercent','alignment','borderWidth','autoSeparators','autoSeparatorLength','autoSeparatorThickness','autoSeparatorOpacity','autoSeparatorColor'): config['appearance'].pop(key)
        config['behavior'].pop('activationFollowsPanel');config['behavior'].pop('errorMode')
        config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=11,column=2,customIcon='folder')]
        b.write_config(config);before=(b.ROOT/'config.json').read_bytes()
        loaded=b.load();self.assertEqual(loaded['appearance']['side'],'right');self.assertEqual(loaded['appearance']['lengthMode'],'full')
        self.assertEqual(loaded['pages'],config['pages']);self.assertEqual(loaded['behavior']['settingsKey'],config['behavior']['settingsKey'])
        self.assertEqual((b.ROOT/'config.json').read_bytes(),before)
        b.handle(dict(action='save',config=loaded))
        self.assertTrue(any(path.read_bytes()==before for path in b.ROOT.glob('config.json.bak.*')))

    def test_native_shell_palette_wins_over_stale_waybar_css_and_refreshes(self):
        root=Path(os.environ['XDG_STATE_HOME'])/'omarchy/current/theme';root.mkdir(parents=True)
        (root/'colors.toml').write_text('background="#222222"\nforeground="#eeeeee"\naccent="#dd8844"\n')
        (root/'shell.toml').write_text('[bar]\nbackground="#333333"\ntext="#fafafa"\nbackground-alpha=0.8\n')
        waybar=b.CONFIG/'waybar';waybar.mkdir(parents=True);(waybar/'style.css').write_text('window#waybar {background:#000000;color:#111111;}')
        palette=b.theme();self.assertEqual(palette['background'],'#333333');self.assertEqual(palette['foreground'],'#fafafa');self.assertEqual(palette['accent'],'#dd8844');self.assertEqual(palette['opacity'],0.8)
        (root/'colors.toml').write_text('background="#222222"\nforeground="#eeeeee"\naccent="#44aadd"\n')
        self.assertEqual(b.theme()['accent'],'#44aadd')

    def test_new_settings_validation(self):
        for key,value in (('side','diagonal'),('borderWidth',-1),('lengthMode','rotate'),('autoSeparatorOpacity',2)):
            config=copy.deepcopy(b.DEFAULT);config['appearance'][key]=value
            with self.subTest(key=key),self.assertRaises(ValueError):b.validate(config)
