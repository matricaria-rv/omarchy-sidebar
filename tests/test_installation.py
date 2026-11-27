import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import unittest
from unittest.mock import patch

import test_backend as baseline

b = baseline.b
PROJECT = Path(__file__).parents[1]
spec = importlib.util.spec_from_file_location('sidebar_install', PROJECT/'scripts/install.py')
installer = importlib.util.module_from_spec(spec)
with patch.dict(sys.modules, backend=b):
    spec.loader.exec_module(installer)


class InstallationTests(unittest.TestCase):
    setUp = baseline.BackendTests.setUp

    def run_install(self, *arguments, fail_reload=False, binds=None):
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True, exist_ok=True)
        if not main.exists(): main.write_text('-- personal\n')
        fake_bin = Path(self.temp.name)/'bin'; fake_bin.mkdir(exist_ok=True)
        hyprctl = fake_bin/'hyprctl'
        hyprctl.write_text('#!/bin/bash\ncase "$1" in\n-j) echo ' + b.shlex.quote(json.dumps(binds or [])) + ';;\nreload) echo ok;;\nconfigerrors) ' + ('echo "test reload failure"' if fail_reload else ':') + ';;\nesac\n')
        hyprctl.chmod(0o755)
        env=dict(os.environ, HOME=self.temp.name, XDG_CONFIG_HOME=str(self.config), PATH=str(fake_bin)+os.pathsep+os.environ['PATH'])
        return subprocess.run([str(PROJECT/'install.sh'), *arguments], capture_output=True, text=True, env=env)

    def test_conflict_message_describes_dispatcher_and_safe_candidates(self):
        config = b.validate(b.DEFAULT)
        config['behavior'].update(toggleKey='SUPER + Z', settingsKey='SUPER + SHIFT + Z')
        bindings=[dict(modmask=64,key='z',dispatcher='workspace',arg='23'),
                  dict(modmask=65,key='z',dispatcher='workspace',arg='24')]
        with self.assertRaises(RuntimeError) as context:
            b.check_conflicts(config, bindings)
        message=str(context.exception)
        self.assertIn('workspace 23', message)
        self.assertIn('workspace 24', message)
        self.assertIn('--toggle-key "SUPER + ALT + Z"', message)
        self.assertIn('--no-integrate', message)

    def test_candidates_exclude_occupied_keys(self):
        bindings=[dict(modmask=72,key='z',dispatcher='exec',arg='existing')]
        self.assertNotIn(b.SHORTCUT_PAIRS[0], b.available_shortcuts(bindings))
        self.assertIn(b.SHORTCUT_PAIRS[1], b.available_shortcuts(bindings))

    def test_shortcut_overrides_preserve_existing_binding(self):
        bindings=[dict(modmask=64,key='z',dispatcher='workspace',arg='23')]
        result=self.run_install('--toggle-key','SUPER + ALT + Z', '--settings-key','SUPER + ALT + SHIFT + Z', binds=bindings)
        self.assertEqual(result.returncode,0,result.stderr)
        config=b.load()
        self.assertEqual(config['behavior']['toggleKey'],'SUPER + ALT + Z')
        generated=(b.ROOT/'hyprland.lua').read_text()
        self.assertNotIn('unbind', generated)
        self.assertIn('SUPER + ALT + Z',generated)

    def test_suggestions_are_read_only(self):
        result=self.run_install('--suggest-shortcuts')
        self.assertEqual(result.returncode,0,result.stderr)
        self.assertIn('Available pair',result.stdout)
        self.assertFalse(b.ROOT.exists())
        self.assertFalse((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())

    def test_no_integrate_does_not_allow_shortcut_overrides_to_desynchronize_files(self):
        result=self.run_install('--no-integrate', '--settings-key', 'SUPER + ALT + F10')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('omit --no-integrate', result.stderr)
        self.assertFalse(b.ROOT.exists())
        self.assertFalse((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())

    def test_fresh_failed_install_has_no_launcher_or_partial_code(self):
        result=self.run_install(fail_reload=True)
        self.assertNotEqual(result.returncode,0)
        self.assertNotIn('Traceback',result.stderr)
        home=Path(self.temp.name)
        self.assertFalse((home/'.local/bin/omarchy-sidebar').is_symlink())
        self.assertFalse((home/'.local/share/omarchy-sidebar').exists())
        for name in ('installed','hyprland.lua','config.json'):
            self.assertFalse((b.ROOT/name).exists())
        self.assertEqual((self.config/'hypr/hyprland.lua').read_text(),'-- personal\n')

    def test_failed_upgrade_preserves_old_code_config_and_launcher(self):
        self.assertEqual(self.run_install().returncode,0)
        home=Path(self.temp.name)
        script=home/'.local/share/omarchy-sidebar/scripts/omarchy-sidebar'
        script.write_text(script.read_text()+'\n# old local version\n')
        paths=[script,b.ROOT/'config.json',b.ROOT/'hyprland.lua',b.ROOT/'installed',self.config/'hypr/hyprland.lua']
        before={p:p.read_bytes() for p in paths}
        link=home/'.local/bin/omarchy-sidebar'
        old_link=os.readlink(link)
        result=self.run_install('--toggle-key','SUPER + ALT + Z',fail_reload=True)
        self.assertNotEqual(result.returncode,0)
        self.assertEqual(before,{p:p.read_bytes() for p in paths})
        self.assertEqual(os.readlink(link),old_link)

    def test_old_partial_launcher_is_preserved_on_conflict_and_repaired_on_success(self):
        home=Path(self.temp.name)
        script=home/'.local/share/omarchy-sidebar/scripts/omarchy-sidebar'
        script.parent.mkdir(parents=True);script.write_text('# old partial install\n')
        link=home/'.local/bin/omarchy-sidebar';link.parent.mkdir(parents=True);link.symlink_to(script)
        result=self.run_install(binds=[dict(modmask=72,key='z',dispatcher='workspace',arg='23')])
        self.assertNotEqual(result.returncode,0)
        self.assertEqual(script.read_text(),'# old partial install\n')
        self.assertTrue(link.is_symlink())
        self.assertFalse((b.ROOT/'installed').exists())
        result=self.run_install('--no-integrate')
        self.assertEqual(result.returncode,0,result.stderr)
        self.assertIn('scripts/runtime.py',script.read_text())
        self.assertTrue(list(script.parent.parent.glob('scripts.bak.*')))

    def test_publication_failure_rolls_back_new_install(self):
        original=os.replace
        def fail(source,destination):
            if Path(destination)==Path(self.temp.name)/'.local/bin/omarchy-sidebar':
                raise OSError('simulated publication failure')
            return original(source,destination)
        with patch.dict(os.environ, HOME=self.temp.name), patch.object(installer.os,'replace',side_effect=fail):
            with self.assertRaisesRegex(OSError,'publication failure'):
                installer.install(PROJECT,integrate=False)
        self.assertFalse((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())
        self.assertFalse((Path(self.temp.name)/'.local/share/omarchy-sidebar').exists())
        self.assertFalse((b.ROOT/'config.json').exists())

    def test_repeated_launch_and_stop_target_same_canonical_config(self):
        root=Path(self.temp.name)/'repo with spaces'
        (root/'scripts').mkdir(parents=True)
        shutil.copy2(PROJECT/'scripts/omarchy-sidebar',root/'scripts/omarchy-sidebar')
        link=Path(self.temp.name)/'launcher';link.symlink_to(root/'scripts/omarchy-sidebar')
        fake_bin=Path(self.temp.name)/'bin';fake_bin.mkdir()
        capture=Path(self.temp.name)/'calls'
        qs=fake_bin/'python3'
        qs.write_text('#!/usr/bin/python3\nimport json,os,sys\nwith open(os.environ["SIDEBAR_TEST_CALLS"],"a") as f: f.write(json.dumps(sys.argv[1:])+"\\n")\n')
        qs.chmod(0o755)
        env=dict(os.environ, PATH=str(fake_bin)+os.pathsep+os.environ['PATH'],SIDEBAR_TEST_CALLS=str(capture))
        for action in ('start','start','stop','start','status'):
            subprocess.run([str(link),action],env=env,cwd='/',check=True)
        calls=[json.loads(line) for line in capture.read_text().splitlines()]
        expected=str(root/'qml')
        self.assertEqual(calls[0],[str(root/'scripts/runtime.py'),'start'])
        self.assertEqual(calls[0],calls[1]);self.assertEqual(calls[0],calls[3])
        self.assertEqual(calls[2],[str(root/'scripts/runtime.py'),'stop'])
        self.assertEqual(calls[4],[str(root/'scripts/runtime.py'),'status'])
