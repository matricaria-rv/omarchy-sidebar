import copy
from pathlib import Path
import unittest
import test_backend as baseline
b=baseline.b

class BlockGeometryTests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def config_with_pins(self):
        config=b.load();config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=7,column=2,customIcon='folder-blue')]
        config['pages'][0]['separators']=[dict(kind='separator',id='internal',position=1,autoColor=True),dict(kind='separator',id='boundary',position=3,autoColor=False,color='#123456')]
        return config

    def test_legacy_geometry_values_are_retained_on_read_without_file_changes(self):
        config=self.config_with_pins()
        for key in ('cellSize','circularOuterDiameter','circularInnerDiameter','circularRadialPosition','circularAngularOffset'):config['appearance'].pop(key,None)
        config['appearance']['modeStyles']={'linear':dict(carouselIconSize=32,carouselSpacing=16),'circular':dict(carouselIconSize=64,carouselSpacing=24)}
        b.write_config(config);raw=(b.ROOT/'config.json').read_bytes();loaded=b.load()
        self.assertEqual((b.ROOT/'config.json').read_bytes(),raw);self.assertEqual(loaded['pages'],config['pages']);self.assertEqual(loaded['behavior'],config['behavior']);self.assertEqual(loaded['appearance']['modeStyles'],config['appearance']['modeStyles'])
        self.assertEqual(loaded['appearance']['cellSize'],0);self.assertEqual(loaded['appearance']['circularInnerDiameter'],-1)

    def test_independent_circle_controls_and_shared_sizes_roundtrip_with_presets(self):
        config=self.config_with_pins();config['appearance'].update(iconSize=64,cellSize=80,spacing=8,blockSpacing=96,displayMode='circular',circularRows=3)
        config['appearance']['modeStyles']={'circular':dict(circularOuterDiameter=900,circularInnerDiameter=240,circularRadialPosition=70,circularAngularOffset=-25,carouselRotateIcons=False)}
        config['stylePresets']=[dict(id='blocks',name='Blocks',appearance=copy.deepcopy(config['appearance']))]
        saved=b.handle(dict(action='save',config=config))['config'];self.assertEqual(saved,config);self.assertEqual(b.load(),config)
        path=b.ROOT/'blocks.zip';b.handle(dict(action='archive-export',config=dict(path=str(path))))
        preview=b.handle(dict(action='archive-preview',config=dict(path=str(path))))['archive']
        restored=b.handle(dict(action='archive-import',config=dict(path=str(path),fingerprint=preview['fingerprint'])))['config'];self.assertEqual(restored,config)

    def test_invalid_diameters_positions_and_cell_sizes_rejected_atomically(self):
        config=b.load();raw=(b.ROOT/'config.json').read_bytes()
        for patch in ({'circularOuterDiameter':63},{'circularOuterDiameter':500,'circularInnerDiameter':500},{'circularInnerDiameter':-2},{'circularRadialPosition':101},{'circularAngularOffset':361},{'cellSize':257},{'cellSize':True}):
            for nested in (False,True):
                if nested and 'cellSize' in patch:continue
                invalid=copy.deepcopy(config)
                if nested:invalid['appearance']['modeStyles']={'circular':patch}
                else:invalid['appearance'].update(patch)
                with self.subTest(patch=patch,nested=nested),self.assertRaises(ValueError):b.handle(dict(action='save',config=invalid))
                self.assertEqual((b.ROOT/'config.json').read_bytes(),raw)

    def test_reinstallation_keeps_rectangular_block_parameters_and_existing_keys(self):
        from test_installation import InstallationTests
        config=self.config_with_pins();config['appearance'].update(cellSize=72,iconSize=48,circularRows=3,circularOuterDiameter=800,circularInnerDiameter=200,circularRadialPosition=60,circularAngularOffset=15)
        config['stylePresets']=[dict(id='preset',name='Preset',appearance=copy.deepcopy(config['appearance']))]
        saved=b.handle(dict(action='save',config=config))['config']
        for _ in range(2):
            result=InstallationTests.run_install(self);self.assertEqual(result.returncode,0,result.stderr);self.assertEqual(b.load(),saved)
