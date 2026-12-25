import copy
import json
from pathlib import Path
import unittest
import test_backend as baseline
b=baseline.b

class AppearanceTests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def config_with_pins(self):
        config=b.load();config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=11,column=2,windowClass='files')]
        config['pages'][0]['separators']=[dict(id='group',kind='separator',position=3,text='GROUP',displayMode='lineText',autoColor=True)]
        return config

    def test_legacy_presentation_migration_preserves_content_and_backup(self):
        config=self.config_with_pins();config['appearance'].update(displayMode='circular',carouselIconSize=64,modeStyles={'circular':{'circularRows':3}})
        b.write_config(config);raw=(b.ROOT/'config.json').read_bytes();loaded=b.load()
        self.assertEqual(loaded['pages'],config['pages'])
        self.assertEqual(loaded['behavior'],config['behavior'])
        self.assertNotIn('displayMode',loaded['appearance'])
        self.assertNotIn('modeStyles',loaded['appearance'])
        self.assertTrue(any(p.read_bytes()==raw for p in b.ROOT.glob('config.json.bak.*')))
        count=len(list(b.ROOT.glob('config.json.bak.*')));self.assertEqual(b.load(),loaded)
        self.assertEqual(len(list(b.ROOT.glob('config.json.bak.*'))),count)

    def test_named_presets_only_contain_valid_appearance_and_are_preserved(self):
        config=self.config_with_pins();style=copy.deepcopy(config['appearance']);style.update(displayMode='circular',circularRows=3,heroOffsetX=-20)
        config['stylePresets']=[dict(id='work',name='Робота',appearance=style)]
        saved=b.handle(dict(action='save',config=config))['config'];self.assertEqual(saved['pages'],config['pages']);self.assertEqual(saved['behavior'],config['behavior']);self.assertEqual(b.load(),saved)
        for mutate in (lambda v:v['stylePresets'].append(copy.deepcopy(v['stylePresets'][0])),lambda v:v['stylePresets'][0].update(name=''),lambda v:v['stylePresets'][0].update(pages=[]),lambda v:v['stylePresets'][0]['appearance'].update(command='true'),lambda v:v['stylePresets'][0].update(appearance=None)):
            invalid=copy.deepcopy(config);mutate(invalid)
            with self.assertRaises(ValueError):b.validate(invalid)

    def test_preset_assets_export_import_and_disabled_states_are_portable(self):
        config=self.config_with_pins();style=copy.deepcopy(config['appearance']);style['decorations']={'enabled':False,'center':dict(image=str(Path(__file__).with_name('fixtures')/'icon.svg'))}
        config['stylePresets']=[dict(id='archived',name='Archived',appearance=style)]
        saved=b.handle(dict(action='save',config=config))['config'];ref=saved['stylePresets'][0]['appearance']['decorations']['center']['image'];self.assertTrue(ref.startswith('icons/'))
        path=b.ROOT/'preset.zip';b.handle(dict(action='archive-export',config=dict(path=str(path))))
        preview=b.handle(dict(action='archive-preview',config=dict(path=str(path))))['archive'];self.assertEqual(preview['icons'],1)
        (b.ROOT/ref).unlink();restored=b.handle(dict(action='archive-import',config=dict(path=str(path),fingerprint=preview['fingerprint'])))['config']
        self.assertEqual(restored,saved);self.assertTrue((b.ROOT/ref).exists())

    def test_reinstallation_keeps_mode_maps_presets_pins_keys(self):
        from test_installation import InstallationTests
        config=self.config_with_pins();config['appearance']['modeStyles']={'circular':{'circularRows':2,'arcBoundarySeparators':True,'heroOffsetX':30}}
        config['stylePresets']=[dict(id='s',name='Style',appearance=copy.deepcopy(config['appearance']))]
        saved=b.handle(dict(action='save',config=config))['config']
        for _ in range(2):
            result=InstallationTests.run_install(self);self.assertEqual(result.returncode,0,result.stderr);self.assertEqual(b.load(),saved)
