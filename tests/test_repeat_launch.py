import copy
import json
import os
from pathlib import Path
import shlex
import sys
import time
import unittest
from unittest.mock import patch
import test_backend as baseline
b=baseline.b


class RepeatLaunchTests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def config_with_repeat(self,command):
        config=b.load()
        config['pages'][0]['items']=[dict(kind='desktop',name='Browser',desktopId='google-chrome.desktop',icon='google-chrome',row=5,column=2,windowClass='Google-chrome',repeatCommand=command)]
        return config

    def test_optional_repeat_command_roundtrip_preserves_shortcut_and_keys(self):
        config=self.config_with_repeat('google-chrome-stable --new-window')
        response=b.handle(dict(action='save',config=config))
        self.assertEqual(response['config'],config);self.assertEqual(b.load(),config)
        config['pages'][0]['items'][0]['repeatCommand']=''
        b.handle(dict(action='save',config=config));self.assertEqual(b.load()['pages'][0]['items'][0]['repeatCommand'],'')
        del config['pages'][0]['items'][0]['repeatCommand'];b.handle(dict(action='save',config=config))
        self.assertNotIn('repeatCommand',b.load()['pages'][0]['items'][0])

    def test_invalid_repeat_commands_do_not_modify_saved_config(self):
        original=b.load();raw=(b.ROOT/'config.json').read_bytes()
        for value in (None,1,{},[],True,'bad\0command','x'*8193):
            config=copy.deepcopy(original);config['pages'][0]['items']=[dict(kind='command',name='test',command='true',row=0,column=0,repeatCommand=value)]
            with self.subTest(value=type(value).__name__),self.assertRaises(ValueError):b.handle(dict(action='save',config=config))
            self.assertEqual((b.ROOT/'config.json').read_bytes(),raw)

    def test_repeat_payload_uses_async_service_launcher_without_changing_pinned_entry(self):
        command='google-chrome-stable --new-window'
        config=self.config_with_repeat(command);b.handle(dict(action='save',config=config))
        with patch.dict(os.environ,OMARCHY_SIDEBAR_SERVICE='1'),patch.object(b.shutil,'which',return_value='/usr/bin/uwsm-app'),patch.object(b.launching,'spawn',return_value='repeat-job') as spawn:
            result=b.handle(dict(action='launch',config=dict(kind='command',name='Browser',command=command)))
        self.assertEqual(result['launchId'],'repeat-job')
        self.assertEqual(spawn.call_args.args[0],['uwsm-app','--','/bin/sh','-c',command])
        self.assertEqual(b.load(),config)

    def test_real_harmless_repeat_command_handles_spaces_unicode_and_special_characters(self):
        marker=Path(self.temp.name)/'Повторний запуск #?%.txt'
        command=shlex.join([sys.executable,'-c','from pathlib import Path;Path('+repr(str(marker))+').write_text("ok")'])
        config=self.config_with_repeat(command);b.handle(dict(action='save',config=config))
        result=b.handle(dict(action='launch',config=dict(kind='command',name='Browser',command=command)))
        self.assertTrue(result['launchId']);deadline=time.monotonic()+3
        while not marker.exists() and time.monotonic()<deadline:time.sleep(0.01)
        self.assertEqual(marker.read_text(),'ok');self.assertEqual(b.load(),config)

    def test_repeat_only_archive_requires_consent_warns_and_never_executes_on_import(self):
        command='google-chrome-stable --new-window'
        config=self.config_with_repeat(command);b.handle(dict(action='save',config=config))
        target=Path(self.temp.name)/'repeat.zip'
        with self.assertRaises(ValueError):b.handle(dict(action='archive-export',config=dict(path=str(target))))
        self.assertFalse(target.exists())
        b.handle(dict(action='archive-export',config=dict(path=str(target),includeCommands=True)))
        preview=b.handle(dict(action='archive-preview',config=dict(path=str(target))))['archive']
        self.assertEqual(preview['commands'],1)
        with patch.object(b.launching,'spawn') as spawn:
            restored=b.handle(dict(action='archive-import',config=dict(path=str(target),fingerprint=preview['fingerprint'])))
        spawn.assert_not_called();self.assertEqual(restored['config'],config)

    def test_plain_desktop_launch_does_not_execute_repeat_override(self):
        config=self.config_with_repeat('google-chrome-stable --new-window');b.handle(dict(action='save',config=config))
        item=config['pages'][0]['items'][0]
        with patch.object(b,'launch_desktop',return_value='normal-job') as desktop,patch.object(b,'launch_command') as custom:
            result=b.handle(dict(action='launch',config=item))
        desktop.assert_called_once_with('google-chrome.desktop');custom.assert_not_called()
        self.assertEqual(result['launchId'],'normal-job');self.assertEqual(b.load(),config)
