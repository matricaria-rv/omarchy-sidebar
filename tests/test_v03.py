"""Additive schema migration, folder dispatch and durable icon assets."""
import copy
import json
import os
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch

import test_backend as baseline

b = baseline.b
PNG = (Path(__file__).parent/'fixtures/icon.png').read_bytes()


class V03Tests(unittest.TestCase):
    setUp = baseline.BackendTests.setUp

    def old_config(self):
        config = copy.deepcopy(b.DEFAULT)
        config['appearance'].update(iconSize=64, spacing=7, opacity=0.6, radius=21, autoTheme=False)
        config['behavior'].update(openDelay=250, hideDelay=450)
        config['pages'][0]['items'] = [dict(kind='command', name='kept', command='true', row=10, column=2, icon='utilities-terminal'),
                                      dict(kind='desktop', name='app', desktopId='app.desktop', row=0, column=1, icon='original')]
        return config

    def folder(self, path='/unavailable/Папка з пробілами'):
        return dict(kind='folder', name='Документи', path=path, row=1, column=0, icon='folder')

    def test_old_json_is_unchanged_and_legacy_coordinates_keys_and_style_survive(self):
        config = self.old_config()
        b.write_config(config)
        before = (b.ROOT/'config.json').read_bytes()
        self.assertEqual(b.load(), config)
        self.assertEqual(b.handle(dict(action='load'))['config'], config)
        self.assertEqual((b.ROOT/'config.json').read_bytes(), before)
        self.assertNotIn('separators', b.load()['pages'][0])
        self.assertEqual(config['behavior']['settingsKey'], 'SUPER + ALT + F10')

    def test_new_types_roundtrip_without_reintegrating_hyprland(self):
        config = self.old_config(); b.write_config(config)
        (b.ROOT/'installed').touch()
        config['pages'][0]['items'].append(self.folder())
        config['pages'][0]['separators'] = [dict(kind='separator', position=1), dict(kind='separator', position=1, length=45, thickness=2, opacity=0, offset=-8, color='#aabbcc')]
        with patch.object(b, 'integrate') as integrate:
            reply = b.handle(dict(action='save', config=config))
            integrate.assert_not_called()
        self.assertEqual(reply['config'], b.migrate_separators(config))
        self.assertEqual(reply['config']['pages'][0]['items'][:2], self.old_config()['pages'][0]['items'])
        self.assertEqual(reply['iconRoot'], b.ROOT.as_uri()+'/')
        self.assertTrue(list(b.ROOT.glob('config.json.bak.*')))

    def test_decorations_never_occupy_or_compact_cells(self):
        config = self.old_config()
        config['pages'][0]['separators'] = [dict(kind='separator', position=4.5)]*3
        self.assertEqual(b.validate(config)['pages'][0]['items'], config['pages'][0]['items'])
        config['pages'][0]['items'].append(dict(kind='separator', name='bad', row=0, column=0))
        with self.assertRaises(ValueError): b.validate(config)
        with self.assertRaisesRegex(ValueError, 'Декоративний'): b.handle(dict(action='launch', config={'kind':'separator'}))

    def test_separator_invalid_values_do_not_overwrite_json(self):
        config = self.old_config(); b.write_config(config)
        before = (b.ROOT/'config.json').read_bytes()
        for fields in (dict(position=-1), dict(position=float('nan')), dict(length=101), dict(thickness=0),
                       dict(opacity=True), dict(opacity=float('inf')), dict(offset=2001), dict(color='red')):
            invalid = copy.deepcopy(config)
            invalid['pages'][0]['separators'] = [dict(kind='separator', **fields)]
            with self.subTest(fields=fields), self.assertRaises(ValueError): b.handle(dict(action='save', config=invalid))
        self.assertEqual((b.ROOT/'config.json').read_bytes(), before)

    def test_literal_and_dialog_folder_paths_launch_as_one_encoded_uri_without_shell(self):
        path = Path(self.temp.name)/"Кирилиця ' #?% $(touch nope); папка"
        path.mkdir()
        for value in (str(path), path.as_uri()):
            with self.subTest(value=value), patch.dict(os.environ, OMARCHY_SIDEBAR_SERVICE='0'), \
                    patch.object(b.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, '', '')) as run:
                b.handle(dict(action='launch', config=self.folder(value)))
                self.assertEqual(run.call_args.args[0], ['gio', 'open', path.as_uri()])
                self.assertNotIn('shell', run.call_args.kwargs)

    def test_folder_service_launch_uses_existing_application_scope(self):
        path = Path(self.temp.name)
        with patch.dict(os.environ, OMARCHY_SIDEBAR_SERVICE='1'), patch.object(b.shutil, 'which', return_value='/usr/bin/uwsm-app'), \
                patch.object(b.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, '', '')) as run:
            b.launch_folder(str(path))
        self.assertEqual(run.call_args.args[0], ['uwsm-app', '--', 'gio', 'open', path.as_uri()])

    def test_unavailable_unreadable_and_open_failure_have_messages(self):
        with self.assertRaisesRegex(ValueError, 'Папка недоступна'): b.launch_folder(self.temp.name+'/missing')
        with patch.object(b.os, 'access', return_value=False), self.assertRaisesRegex(ValueError, 'дозволу'):
            b.launch_folder(self.temp.name)
        with patch.object(b.subprocess, 'run', return_value=subprocess.CompletedProcess([], 1, '', 'No default manager')), \
                self.assertRaisesRegex(RuntimeError, 'Не вдалося відкрити папку'):
            b.launch_folder(self.temp.name)

    def test_remote_relative_and_nul_folder_paths_are_rejected(self):
        for path in ('relative/path', 'file://remote/folder', 'file:///a?b', '/a\0b'):
            with self.subTest(path=path), self.assertRaises(ValueError): b.validate(dict(self.old_config(), pages=[dict(id='main', items=[self.folder(path)])]))

    def test_save_copies_and_deduplicates_png_and_keeps_copy_after_source_removed(self):
        source = Path(self.temp.name)/"Іконка # %.PNG"; source.write_bytes(PNG)
        config = self.old_config()
        config['pages'][0]['items'][0]['customIcon'] = source.as_uri()
        config['pages'][0]['items'][1]['customIcon'] = str(source)
        reply = b.handle(dict(action='save', config=config))
        icon = reply['config']['pages'][0]['items'][0]['customIcon']
        self.assertEqual(reply['config']['pages'][0]['items'][1]['customIcon'], icon)
        self.assertRegex(icon, r'^icons/[0-9a-f]{64}\.png$')
        self.assertEqual((b.ROOT/icon).read_bytes(), PNG)
        self.assertEqual(len(list((b.ROOT/'icons').iterdir())), 1)
        source.unlink()
        self.assertEqual(b.handle(dict(action='save', config=reply['config']))['config'], reply['config'])

    def test_svg_jpg_system_icon_and_reset(self):
        svg = Path(self.temp.name)/'image.svg'; svg.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>')
        jpg = Path(self.temp.name)/'image.jpeg'; jpg.write_bytes((Path(__file__).parent/'fixtures/icon.jpg').read_bytes())
        self.assertTrue(b.import_icon(str(svg)).endswith('.svg'))
        self.assertTrue(b.import_icon(str(jpg)).endswith('.jpg'))
        config = self.old_config(); config['pages'][0]['items'][0]['customIcon'] = 'folder-documents'
        saved = b.handle(dict(action='save', config=config))['config']
        self.assertEqual(saved['pages'][0]['items'][0]['customIcon'], 'folder-documents')
        del saved['pages'][0]['items'][0]['customIcon']
        restored = b.handle(dict(action='save', config=saved))['config']
        self.assertEqual(restored, self.old_config())

    def test_bad_icon_import_preserves_last_saved_json(self):
        config = self.old_config(); b.write_config(config)
        before = (b.ROOT/'config.json').read_bytes()
        bad = Path(self.temp.name)/'bad.png'; bad.write_text('not a PNG')
        for source in (str(bad), self.temp.name+'/missing.svg', 'icons/../../outside.png', 'https://example.com/icon.png'):
            invalid = copy.deepcopy(config); invalid['pages'][0]['items'][0]['customIcon'] = source
            with self.subTest(source=source), self.assertRaises(ValueError): b.handle(dict(action='save', config=invalid))
        self.assertEqual((b.ROOT/'config.json').read_bytes(), before)

    def test_icon_assets_survive_repeated_install_and_uninstall(self):
        source = Path(self.temp.name)/'icon.svg'; source.write_text('<svg xmlns="http://www.w3.org/2000/svg"/>')
        config = self.old_config(); config['pages'][0]['items'][0]['customIcon'] = b.import_icon(str(source))
        config['pages'][0]['items'].append(self.folder())
        config['pages'][0]['separators'] = [dict(kind='separator', position=2)]
        b.write_config(config)
        env = dict(os.environ, HOME=self.temp.name, XDG_CONFIG_HOME=str(self.config))
        project = Path(__file__).parents[1]
        asset = b.ROOT/config['pages'][0]['items'][0]['customIcon']
        data = asset.read_bytes(); before = (b.ROOT/'config.json').read_bytes()
        for _ in range(2):
            result = subprocess.run([str(project/'install.sh'), '--no-integrate'], env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(asset.read_bytes(), data)
            self.assertEqual((b.ROOT/'config.json').read_bytes(), before)
        result = subprocess.run([str(project/'uninstall.sh'), '--offline'], env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(asset.read_bytes(), data)
        self.assertEqual((b.ROOT/'config.json').read_bytes(), before)
