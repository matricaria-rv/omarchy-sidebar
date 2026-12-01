import copy
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).parents[1]/'scripts'))
spec = importlib.util.spec_from_file_location('backend', Path(__file__).parents[1] / 'scripts/backend.py')
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)

class BackendTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.config = Path(self.temp.name) / '.config'
        environment = patch.dict(os.environ, OMARCHY_SIDEBAR_SERVICE='0', XDG_STATE_HOME=str(Path(self.temp.name)/'.state'), XDG_RUNTIME_DIR=str(Path(self.temp.name)/'.runtime'))
        environment.start(); self.addCleanup(environment.stop)
        self.patches = [patch.object(b, 'CONFIG', self.config), patch.object(b, 'ROOT', self.config / 'omarchy-sidebar')]
        for p in self.patches:
            p.start()
            self.addCleanup(p.stop)

    def test_roundtrip_sparse_positions_and_hidden_cells(self):
        config = b.load()
        config['pages'][0]['items'] = [dict(kind='command', name='a', command='true', row=11, column=2), dict(kind='desktop', name='b', desktopId='b', row=0, column=0)]
        b.handle({'action':'save','config':config})
        self.assertEqual(b.load(), config)
        config['appearance']['columns'] = 1
        b.handle({'action':'save','config':config})
        self.assertEqual(b.load()['pages'][0]['items'][0]['column'], 2)
        self.assertTrue(list(b.ROOT.glob('config.json.bak.*')))

    def test_invalid_does_not_overwrite(self):
        original = b.load()
        config = copy.deepcopy(original)
        config['appearance']['columns'] = -1
        with self.assertRaises(ValueError):
            b.handle({'action':'save','config':config})
        self.assertEqual(b.load(), original)
        (b.ROOT / 'config.json').write_text('{broken')
        with self.assertRaises(ValueError): b.load()
        self.assertEqual((b.ROOT / 'config.json').read_text(), '{broken')

    def test_duplicate_and_shortcut_injection(self):
        config = copy.deepcopy(b.DEFAULT)
        item = dict(kind='command', name='a', command='true', row=0, column=0)
        config['pages'][0]['items'] = [item, item]
        with self.assertRaises(ValueError): b.validate(config)
        config = copy.deepcopy(b.DEFAULT)
        config['behavior']['toggleKey'] = 'SUPER + Z\nexec = bad'
        with self.assertRaises(ValueError): b.validate(config)

    def test_integration_idempotence_and_removal_both_formats(self):
        for lua in (True, False):
            with self.subTest(lua=lua):
                main = self.config / 'hypr' / ('hyprland.lua' if lua else 'hyprland.conf')
                main.parent.mkdir(parents=True, exist_ok=True)
                main.write_text('-- personal\n' if lua else '# personal\n')
                original = main.read_text()
                b.integrate(b.DEFAULT, check=False)
                first = main.read_text()
                b.integrate(b.DEFAULT, check=False)
                self.assertEqual(first, main.read_text())
                b.integrate(b.DEFAULT, remove=True, check=False)
                self.assertEqual(original.strip(), main.read_text().strip())
                main.unlink()

    def test_conflict_detection(self):
        mask, key = b.shortcut_chord(b.DEFAULT['behavior']['toggleKey'])
        conflict = subprocess.CompletedProcess([], 0, json.dumps([{'modmask':mask,'key':key,'arg':'other-app'}]), '')
        with patch.object(b.subprocess, 'run', return_value=conflict):
            with self.assertRaises(RuntimeError): b.check_conflicts(b.DEFAULT)

    def test_reload_failure_rolls_back(self):
        main = self.config / 'hypr/hyprland.lua'
        main.parent.mkdir(parents=True)
        main.write_text('-- personal settings\n')
        b.ROOT.mkdir(parents=True)
        generated = b.ROOT / 'hyprland.lua'
        generated.write_text('-- previous integration\n')
        (b.ROOT / 'installed').touch()
        def run(args, **kwargs):
            if args[-1] == 'binds': return subprocess.CompletedProcess(args, 0, '[]', '')
            if args[-1] == 'configerrors': return subprocess.CompletedProcess(args, 0, 'test failure', '')
            return subprocess.CompletedProcess(args, 0, 'ok', '')
        with patch.object(b.subprocess, 'run', side_effect=run):
            with self.assertRaises(RuntimeError): b.integrate(b.DEFAULT)
        self.assertEqual(main.read_text(), '-- personal settings\n')
        self.assertEqual(generated.read_text(), '-- previous integration\n')

    def test_desktop_launch_xdg_precedence_and_nested_id(self):
        data = Path(self.temp.name) / 'data'
        applications = data / 'applications'
        nested = applications / 'nested'
        nested.mkdir(parents=True)
        desktop = nested / 'example.desktop'
        desktop.write_text('[Desktop Entry]\nName=Example\nExec=true\nType=Application\n')
        with patch.dict(os.environ, XDG_DATA_HOME=str(data), XDG_DATA_DIRS='/nonexistent'), patch.object(b.launching, 'spawn', return_value='job') as run:
            b.launch_desktop('nested-example')
            self.assertEqual(run.call_args.args[0], ['gio', 'launch', str(desktop)])
            self.assertEqual(run.call_args.args[2],str(b.ROOT))
            with self.assertRaises(ValueError): b.launch_desktop('../missing')

    def test_install_uninstall_isolated_home(self):
        project = Path(__file__).parents[1]
        env = dict(os.environ, HOME=self.temp.name, XDG_CONFIG_HOME=str(self.config))
        for _ in range(2): subprocess.run([str(project/'install.sh'),'--no-integrate'], env=env, check=True, capture_output=True)
        self.assertTrue((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())
        for _ in range(2): subprocess.run([str(project/'uninstall.sh'),'--offline'], env=env, check=True, capture_output=True)
        self.assertTrue((self.config/'omarchy-sidebar/config.json').exists())
        self.assertFalse((Path(self.temp.name)/'.local/bin/omarchy-sidebar').exists())

if __name__ == '__main__': unittest.main()
