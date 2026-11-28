import copy
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import test_backend as baseline
b = baseline.b
spec = importlib.util.spec_from_file_location('sidebar_icon_catalog', Path(__file__).parents[1]/'scripts/icon_catalog.py')
catalog = importlib.util.module_from_spec(spec); spec.loader.exec_module(catalog)


class SeparatorMigrationTests(unittest.TestCase):
    setUp = baseline.BackendTests.setUp

    def legacy(self):
        config = copy.deepcopy(b.DEFAULT)
        config['pages'][0]['items'] = [dict(kind='folder', name='kept', path='/tmp', row=5, column=2, customIcon='folder-documents')]
        config['pages'][0]['separators'] = [dict(kind='separator', position=2, color='#112233', length=45, offset=7), dict(kind='separator', position=2, color='')]
        return config

    def test_legacy_ids_are_deterministic_distinct_and_read_only_until_save(self):
        original = self.legacy(); b.write_config(original)
        before = (b.ROOT/'config.json').read_bytes()
        first, second = b.load(), b.load()
        self.assertEqual(first, second)
        self.assertEqual((b.ROOT/'config.json').read_bytes(), before)
        entries = first['pages'][0]['separators']
        self.assertNotEqual(entries[0]['id'], entries[1]['id'])
        self.assertFalse(entries[0]['autoColor']); self.assertTrue(entries[1]['autoColor'])
        self.assertEqual(entries[0]['color'], '#112233')
        self.assertEqual(first['pages'][0]['items'], original['pages'][0]['items'])

    def test_save_reload_move_delete_keep_identity_manual_color_and_all_other_settings(self):
        original = self.legacy(); b.write_config(original)
        config = b.load(); entry = config['pages'][0]['separators'][0]; identifier = entry['id']
        entry.update(position=4, autoColor=True)
        with patch.object(b,'integrate') as integrate:
            saved = b.handle(dict(action='save', config=config))['config']
            integrate.assert_not_called()
        self.assertEqual(saved['pages'][0]['separators'][0]['id'], identifier)
        self.assertEqual(saved['pages'][0]['separators'][0]['color'], '#112233')
        saved['pages'][0]['separators'] = [s for s in saved['pages'][0]['separators'] if s['id'] != identifier]
        b.handle(dict(action='save', config=saved))
        reloaded = b.load()
        self.assertEqual(len(reloaded['pages'][0]['separators']), 1)
        for key in ('appearance','behavior'): self.assertEqual(reloaded[key], original[key])
        self.assertEqual(reloaded['pages'][0]['items'], original['pages'][0]['items'])

    def test_duplicate_invalid_ids_and_nonboolean_auto_color_are_rejected(self):
        for changes in ({'id':'../bad'}, {'id':9}, {'autoColor':1}):
            config = self.legacy(); config['pages'][0]['separators'][0].update(changes)
            with self.subTest(changes=changes), self.assertRaises(ValueError): b.validate(config)
        config = self.legacy()
        for entry in config['pages'][0]['separators']: entry['id']='same-id'
        with self.assertRaisesRegex(ValueError,'Duplicate'): b.validate(config)

    def test_system_xpm_from_another_theme_can_be_copied_without_new_dependencies(self):
        path = Path(self.temp.name)/'legacy.xpm'
        path.write_text('/* XPM */\nstatic char *i[]={"1 1 1 1","a c #ff0000","a"};\n')
        reference = b.import_icon(path.as_uri())
        self.assertTrue(reference.endswith('.xpm'))
        self.assertEqual((b.ROOT/reference).read_bytes(),path.read_bytes())

    def test_effective_theme_foreground_refresh_is_independent_of_manual_sidebar_colors(self):
        config=self.legacy(); config['appearance'].update(autoTheme=False, foreground='#010101')
        b.write_config(config)
        directory=Path(os.environ['XDG_STATE_HOME'])/'omarchy/current/theme'
        directory.mkdir(parents=True)
        colors=directory/'colors.toml'
        colors.write_text('foreground="#123456"\n')
        self.assertEqual(b.handle(dict(action='load'))['theme']['foreground'],'#123456')
        colors.write_text('foreground="#abcdef"\n')
        reply=b.handle(dict(action='load'))
        self.assertEqual(reply['theme']['foreground'],'#abcdef')
        self.assertEqual(reply['config']['appearance']['foreground'],'#010101')
        self.assertEqual(reply['config']['pages'][0]['separators'][0]['color'],'#112233')


class IconCatalogTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name); self.data = self.home/'data'; self.system = self.home/'system'
        self.config = self.home/'config'
        env = patch.dict(os.environ, HOME=str(self.home), XDG_DATA_HOME=str(self.data), XDG_DATA_DIRS=str(self.system), XDG_CONFIG_HOME=str(self.config))
        env.start(); self.addCleanup(env.stop)

    def theme(self, root, name, entries, inherits=''):
        base = root/name
        directories = sorted({directory for directory, filename, context in entries})
        base.mkdir(parents=True, exist_ok=True)
        ini = '[Icon Theme]\nName='+name+'\nInherits='+inherits+'\nDirectories='+','.join(directories)+'\n'
        for directory in directories:
            context = next(context for d, filename, context in entries if d == directory)
            ini += '\n['+directory+']\nSize='+directory.split('/')[0].split('x')[0]+'\nContext='+context+'\n'
        (base/'index.theme').write_text(ini)
        for directory, filename, context in entries:
            path = base/directory/filename; path.parent.mkdir(parents=True, exist_ok=True); path.write_bytes(b'not decoded by metadata worker')
        return base

    def test_xdg_roots_inheritance_hicolor_loose_icons_and_size_dedup(self):
        user = self.data/'icons'; system = self.system/'icons'
        self.theme(user,'active',[('16/apps','shared.png','Applications'),('48/apps','shared.svg','Applications')], 'parent')
        self.theme(system,'parent',[('48/devices','drive.png','Devices')], 'active')
        self.theme(system,'hicolor',[('48/mimetypes','text-plain.png','MimeTypes')])
        self.theme(self.home/'.icons','active',[('48/places','folder-special.png','Places')])
        pix = self.system/'pixmaps'; pix.mkdir(parents=True); (pix/'loose.png').write_bytes(b'')
        theme, entries = catalog.discover('active')
        by_name = {e['name']:e for e in entries}
        self.assertEqual(theme,'active'); self.assertEqual(len(entries),len(by_name))
        self.assertEqual(set(by_name), {'shared','drive','text-plain','folder-special','loose'})
        self.assertIn('/48/apps/',by_name['shared']['path'])
        self.assertEqual(by_name['drive']['theme'],'parent')
        self.assertEqual(by_name['text-plain']['category'],'documents')
        self.assertEqual(by_name['folder-special']['category'],'folders')

    def test_active_theme_precedence_and_other_installed_themes(self):
        qt = self.config/'qt6ct/qt6ct.conf'; qt.parent.mkdir(parents=True)
        qt.write_text('[Appearance]\nicon_theme=active\n')
        with patch.object(catalog.subprocess,'run') as run:
            self.assertEqual(catalog.active_theme(),'active'); run.assert_not_called()
        self.theme(self.data/'icons','active',[('48/actions','edit-copy.svg','Actions')])
        self.theme(self.system/'icons','other',[('48/status','unique.png','Status')])
        _, entries = catalog.discover()
        self.assertEqual({e['name'] for e in entries},{'edit-copy','unique'})
        self.assertEqual(next(e['category'] for e in entries if e['name']=='unique'),'other')

    def test_streamed_batches_are_bounded_and_do_not_decode_images(self):
        entries = [('48/apps',f'app-{index}.png','Applications') for index in range(300)]
        self.theme(self.data/'icons','active',entries)
        result = subprocess.run([sys.executable,str(Path(catalog.__file__)),'active'], capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode,0,result.stderr)
        rows = [json.loads(line) for line in result.stdout.splitlines()]
        self.assertTrue(rows[-1]['done'])
        self.assertTrue(all(len(row['icons'])<=256 for row in rows))
        names = [entry['name'] for row in rows for entry in row['icons']]
        self.assertEqual(len(names),300); self.assertEqual(len(set(names)),300)

    def test_broken_metadata_and_directory_cycles_do_not_block_discovery(self):
        base=self.data/'icons/broken'; base.mkdir(parents=True)
        (base/'index.theme').write_text('not valid INI')
        (base/'loop').symlink_to(base, target_is_directory=True)
        (base/'icon.png').write_bytes(b'')
        _, entries=catalog.discover('broken')
        self.assertEqual([entry['name'] for entry in entries],['icon'])
