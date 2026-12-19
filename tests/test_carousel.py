import copy
import json
import unittest
import test_backend as baseline
b=baseline.b

class CarouselTests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def test_old_config_load_is_read_only_and_modes_preserve_all_data(self):
        config=b.load()
        for key in tuple(config['appearance']):
            if key.startswith('carousel') or key in ('displayMode','circularPosition'):del config['appearance'][key]
        config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=11,column=2,customIcon='',repeatCommand='true')]
        config['pages'][0]['separators']=[dict(kind='separator',id='s',position=3,displayMode='lineText',text='Група',color='#123456',autoColor=False)]
        path=b.ROOT/'config.json';path.write_text(json.dumps(config));raw=path.read_bytes()
        loaded=b.load();self.assertEqual(path.read_bytes(),raw);self.assertEqual(loaded['appearance']['displayMode'],'grid')
        for mode in ('linear','circular','grid'):
            loaded['appearance'].update(displayMode=mode,carouselLoop=True,carouselRadius=240,carouselIconSize=64,carouselSpacing=24,carouselDuration=300,carouselBackground=False,circularPosition='left',carouselUnit='row')
            response=b.handle(dict(action='save',config=loaded))['config']
            self.assertEqual(response['pages'],config['pages']);self.assertEqual(response['behavior'],config['behavior']);self.assertEqual(b.load(),response)
        self.assertTrue(list(b.ROOT.glob('config.json.bak.*')))

    def test_invalid_carousel_settings_are_rejected_without_writes(self):
        config=b.load();raw=(b.ROOT/'config.json').read_bytes()
        for key,value in [('displayMode','other'),('carouselUnit','block'),('circularPosition','corner'),('carouselRadius',79),('carouselRadius',601),('carouselIconSize',15),('carouselSpacing',129),('carouselDuration',-1),('carouselLoop',1),('carouselBackground','yes'),('carouselDuration',1.5)]:
            invalid=copy.deepcopy(config);invalid['appearance'][key]=value
            with self.subTest(key=key,value=value),self.assertRaises(ValueError):b.handle(dict(action='save',config=invalid))
            self.assertEqual((b.ROOT/'config.json').read_bytes(),raw)

    def test_carousel_archive_roundtrip_preserves_modes_and_shortcuts(self):
        config=b.load();config['appearance'].update(displayMode='circular',circularPosition='bottom',carouselLoop=True)
        b.handle(dict(action='save',config=config));path=str(b.ROOT/'carousel.zip')
        b.handle(dict(action='archive-export',config=dict(path=path)))
        preview=b.handle(dict(action='archive-preview',config=dict(path=path)))['archive']
        result=b.handle(dict(action='archive-import',config=dict(path=path,fingerprint=preview['fingerprint'])))
        self.assertEqual(result['config'],config)
