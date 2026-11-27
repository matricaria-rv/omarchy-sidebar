"""Regression tests for the pre-Hyprland audit; all files live in temporary HOME."""
import copy
import json
import os
from pathlib import Path
import shutil
import stat
import time
import subprocess
import unittest
from unittest.mock import patch

import test_backend as baseline

b = baseline.b


class AuditTests(unittest.TestCase):
    setUp = baseline.BackendTests.setUp

    def test_shortcut_normalization_and_semantic_collision(self):
        config = copy.deepcopy(b.DEFAULT)
        config['behavior']['settingsKey'] = 'SHIFT + SUPER + z'
        self.assertEqual(b.validate(config)['behavior']['settingsKey'], 'SUPER + SHIFT + Z')
        config['behavior']['toggleKey'] = 'SUPER + SHIFT + Z'
        with self.assertRaises(ValueError): b.validate(config)
        config['behavior']['toggleKey'] = 'SUPER + SUPER + Z'
        with self.assertRaises(ValueError): b.validate(config)

    def test_malformed_schema(self):
        invalid = [dict(version=True), dict(version=1.0), dict(appearance=[]), dict(behavior=None), dict(pages=[None]),
                   dict(pages=[dict(id='main', items={})]),
                   dict(pages=[dict(id='main', items=[None])]),
                   dict(appearance=dict(background=3)), dict(behavior=dict(toggleKey=3)),
                   dict(pages=[dict(id='main', items=[dict(kind='command', name='', command='x', row=0, column=0)])])]
        for value in invalid:
            with self.subTest(value=value), self.assertRaises(ValueError): b.validate(value)

    def test_conflict_requires_exact_owned_command(self):
        for arg in ['echo omarchy-sidebar', '/other/omarchy-sidebar toggle', '"broken']:
            mask, key = b.shortcut_chord(b.DEFAULT['behavior']['toggleKey'])
            bind = dict(modmask=mask, key=key, dispatcher='exec', arg=arg)
            with self.subTest(arg=arg), patch.object(b.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, json.dumps([bind]), '')):
                with self.assertRaises(RuntimeError): b.check_conflicts(b.DEFAULT)
        bind['arg'] = b.shlex_command(str(Path.home()/'.local/bin/omarchy-sidebar'), 'toggle')
        with patch.object(b.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, json.dumps([bind]), '')):
            b.check_conflicts(b.DEFAULT)

    def test_save_appearance_does_not_reload_hyprland(self):
        config = b.load()
        (b.ROOT/'installed').touch()
        config['appearance']['spacing'] = 0
        config['behavior']['hideDelay'] = 0
        with patch.object(b.subprocess, 'run') as run:
            b.handle(dict(action='save', config=config))
            run.assert_not_called()
        self.assertEqual(b.load()['appearance']['spacing'], 0)

    def test_save_failure_restores_integration_and_config(self):
        config = b.load()
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True)
        main.write_text('-- personal\n')
        b.integrate(config, check=False)
        paths = [main, b.ROOT/'hyprland.lua', b.ROOT/'config.json', b.ROOT/'installed']
        snapshot = {p: p.read_bytes() for p in paths}
        config['behavior']['toggleKey'] = 'SUPER + X'
        original_atomic = b.atomic
        def fail(path, content):
            if path == b.ROOT/'config.json' and 'SUPER + X' in content:
                raise OSError('disk full')
            original_atomic(path, content)
        with patch.object(b, 'check_conflicts'), patch.object(b, 'atomic', side_effect=fail), patch.object(b.subprocess, 'run'):
            with self.assertRaisesRegex(OSError, 'disk full'):
                b.handle(dict(action='save', config=config))
        self.assertEqual(snapshot, {p: p.read_bytes() for p in paths})

    def test_reload_failure_restores_saved_json_and_marker(self):
        config = b.load()
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True)
        main.write_text('-- personal\n')
        config['behavior']['toggleKey'] = 'SUPER + X'
        def run(args, **kwargs):
            output = '[]' if args[-1] == 'binds' else 'invalid config' if args[-1] == 'configerrors' else 'ok'
            return subprocess.CompletedProcess(args, 0, output, '')
        with patch.object(b.subprocess, 'run', side_effect=run):
            with self.assertRaises(RuntimeError): b.integrate(config, persist=True)
        self.assertEqual(b.load(), b.DEFAULT)
        self.assertFalse((b.ROOT/'installed').exists())
        self.assertFalse((b.ROOT/'hyprland.lua').exists())
        self.assertEqual(main.read_text(), '-- personal\n')

    def test_atomic_keeps_permissions_and_skips_unchanged_backup(self):
        b.load()
        main = self.config/'hypr/test.conf'
        b.atomic(main, 'original')
        main.chmod(0o640)
        b.atomic(main, 'changed')
        self.assertEqual(stat.S_IMODE(main.stat().st_mode), 0o640)
        b.write_config(b.load())
        count = len(list(b.ROOT.glob('config.json.bak.*')))
        b.write_config(b.load())
        self.assertEqual(count, len(list(b.ROOT.glob('config.json.bak.*'))))

    def test_rejected_symlink_is_preserved(self):
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True)
        target = self.config/'personal.lua'
        target.write_text('-- original\n')
        main.symlink_to(target)
        with patch.object(b.subprocess, 'run') as run:
            with self.assertRaises(RuntimeError): b.integrate(b.DEFAULT)
            run.assert_not_called()
        self.assertTrue(main.is_symlink())
        self.assertEqual(target.read_text(), '-- original\n')

    def test_theme_validates_colors(self):
        path = self.config/'omarchy/current/theme/colors.toml'
        path.parent.mkdir(parents=True)
        path.write_text('background = 12\nforeground = "#abcdef"\naccent = "bad"\n')
        self.assertEqual({k:b.theme()[k] for k in ('background','foreground','accent')}, dict(background=b.DEFAULT['appearance']['background'], foreground='#abcdef', accent=b.DEFAULT['appearance']['accent']))

    def test_real_json_lines_roundtrip_and_error_recovery(self):
        config = copy.deepcopy(b.DEFAULT)
        config['appearance']['columns'] = 4
        requests = [dict(action='load'), dict(action='unknown'), dict(action='save', config=config), dict(action='load')]
        env = dict(os.environ, XDG_CONFIG_HOME=str(self.config))
        result = subprocess.run(['python3', str(Path(b.__file__))], input='\n'.join(json.dumps(r) for r in requests)+'\n', text=True, capture_output=True, env=env, check=True)
        replies = [json.loads(line) for line in result.stdout.splitlines()]
        self.assertEqual(len(replies), 4)
        self.assertIn('error', replies[1])
        self.assertEqual(replies[2]['config'], config)
        self.assertEqual(replies[3]['config'], config)

    def test_installer_preserves_foreign_broken_symlink(self):
        launcher = Path(self.temp.name)/'.local/bin/omarchy-sidebar'
        launcher.parent.mkdir(parents=True)
        launcher.symlink_to('/nonexistent/foreign-launcher')
        result = self.run_script('install.sh', '--no-integrate')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(os.readlink(launcher), '/nonexistent/foreign-launcher')
        self.assertFalse((Path(self.temp.name)/'.local/share/omarchy-sidebar').exists())

    def run_script(self, name, *args):
        env = dict(os.environ, HOME=self.temp.name, XDG_CONFIG_HOME=str(self.config))
        return subprocess.run([str(Path(__file__).parents[1]/name), *args], env=env, capture_output=True, text=True)

    def test_installer_checks_all_flags_and_uninstall_preserves_unrelated(self):
        self.assertEqual(self.run_script('install.sh', '--no-integrate', '--install-deps').returncode, 0)
        self.assertNotEqual(self.run_script('install.sh', '--typo').returncode, 0)
        app = Path(self.temp.name)/'.local/share/omarchy-sidebar'
        (app/'personal.txt').write_text('keep')
        self.assertEqual(self.run_script('uninstall.sh', '--offline').returncode, 0)
        self.assertEqual((app/'personal.txt').read_text(), 'keep')

    def test_uninstaller_refuses_symlinked_install_dir(self):
        app = Path(self.temp.name)/'.local/share/omarchy-sidebar'
        target = Path(self.temp.name)/'personal'
        target.mkdir(); (target/'scripts').mkdir(); (target/'scripts/keep').touch()
        app.parent.mkdir(parents=True); app.symlink_to(target)
        self.assertNotEqual(self.run_script('uninstall.sh', '--offline').returncode, 0)
        self.assertTrue((target/'scripts/keep').exists())

    def test_doctor_does_not_create_config(self):
        with patch.object(b.subprocess, 'run', side_effect=OSError('no IPC')), patch('builtins.print'):
            b.doctor()
        self.assertFalse(b.ROOT.exists())

    def test_generated_lua_parses_with_unicode_path(self):
        if not shutil.which('luac'): self.skipTest('luac not available')
        root = self.config/'sidebar-тест'
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True); main.write_text('-- original\n')
        with patch.object(b, 'ROOT', root):
            b.integrate(b.DEFAULT, check=False)
            subprocess.run(['luac', '-p', str(root/'hyprland.lua'), str(main)], check=True)


    def test_full_install_uninstall_with_simulated_hyprctl(self):
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True); main.write_text('-- keep my settings\n')
        fake_bin = Path(self.temp.name)/'bin'
        fake_bin.mkdir()
        hyprctl = fake_bin/'hyprctl'
        hyprctl.write_text('#!/bin/bash\nif [[ "$1" == -j ]]; then echo "[]"; elif [[ "$1" == reload ]]; then echo ok; fi\n')
        hyprctl.chmod(0o755)
        with patch.dict(os.environ, PATH=str(fake_bin)+os.pathsep+os.environ['PATH']):
            for _ in range(2):
                result = self.run_script('install.sh')
                self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(main.read_text().count('-- BEGIN omarchy-sidebar'), 1)
            self.assertTrue((b.ROOT/'installed').exists())
            self.assertEqual(self.run_script('uninstall.sh').returncode, 0)
        self.assertEqual(main.read_text().strip(), '-- keep my settings')
        self.assertFalse((b.ROOT/'installed').exists())
        self.assertTrue((b.ROOT/'config.json').exists())

    def test_preflight_failure_creates_no_launcher_or_app(self):
        result = self.run_script('install.sh')
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())
        self.assertFalse((Path(self.temp.name)/'.local/share/omarchy-sidebar').exists())

    def test_real_gio_dispatch_without_graphical_program(self):
        if not shutil.which('gio'): self.skipTest('gio is unavailable')
        data = Path(self.temp.name)/'data'
        apps = data/'applications'; apps.mkdir(parents=True)
        marker = Path(self.temp.name)/'launched'
        script = Path(self.temp.name)/'probe.py'
        script.write_text('from pathlib import Path\nimport sys\nPath(sys.argv[1]).write_text("ok")\n')
        (apps/'probe.desktop').write_text(f'[Desktop Entry]\nType=Application\nName=Sidebar Test Probe\nExec=python3 "{script}" "{marker}"\nTerminal=false\nStartupNotify=false\n')
        with patch.dict(os.environ, XDG_DATA_HOME=str(data), XDG_DATA_DIRS='/nonexistent'):
            b.launch_desktop('probe')
        deadline = time.monotonic() + 3
        while not marker.exists() and time.monotonic() < deadline:
            time.sleep(0.01)
        self.assertTrue(marker.exists(), 'GIO did not launch the non-graphical probe')
        self.assertEqual(marker.read_text(), 'ok')

    def test_malformed_integration_markers_do_not_change_files(self):
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True)
        for contents in ('-- BEGIN omarchy-sidebar\n', '-- END omarchy-sidebar\n-- BEGIN omarchy-sidebar\n'):
            main.write_text(contents)
            with self.subTest(contents=contents), self.assertRaises(RuntimeError):
                b.integrate(b.DEFAULT, check=False)
            self.assertEqual(main.read_text(), contents)
            self.assertFalse((b.ROOT/'installed').exists())

    def test_unknown_generated_config_is_not_overwritten_or_removed(self):
        main = self.config/'hypr/hyprland.lua'
        main.parent.mkdir(parents=True); main.write_text('-- user\n')
        b.ROOT.mkdir(parents=True)
        generated = b.ROOT/'hyprland.lua'; generated.write_text('-- user integration\n')
        with self.assertRaises(RuntimeError): b.integrate(b.DEFAULT, check=False)
        b.integrate(b.DEFAULT, remove=True, check=False)
        self.assertEqual(generated.read_text(), '-- user integration\n')
        self.assertEqual(main.read_text(), '-- user\n')

    def test_unintegrated_trial_can_be_removed_with_symlinked_main(self):
        target = self.config/'personal.lua'
        target.parent.mkdir(parents=True); target.write_text('-- user\n')
        main = self.config/'hypr/hyprland.lua'; main.parent.mkdir()
        main.symlink_to(target)
        self.assertEqual(self.run_script('install.sh', '--no-integrate').returncode, 0)
        result = self.run_script('uninstall.sh', '--offline')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(main.is_symlink())
        self.assertEqual(target.read_text(), '-- user\n')

    def test_remove_owned_orphans_without_main_config(self):
        b.ROOT.mkdir(parents=True)
        for name in ('installed', 'hyprland.lua'):
            (b.ROOT/name).touch()
        b.integrate(b.DEFAULT, remove=True, check=False)
        self.assertFalse((b.ROOT/'installed').exists())
        self.assertFalse((b.ROOT/'hyprland.lua').exists())
