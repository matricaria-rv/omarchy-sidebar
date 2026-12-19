import copy
import hashlib
import json
from pathlib import Path
import unittest
from unittest.mock import patch
import zipfile
import test_backend as baseline
b=baseline.b

class DecorationTests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def decorated(self):
        config=b.load();fixture=Path(__file__).with_name('fixtures')
        config['appearance']['decorations']={'hovered':dict(image=str(fixture/'icon.svg'),scale=1.5,opacity=0.8,colorMode='accent',spin=True,spinSpeed=-25),'center':dict(image=str(fixture/'icon.png'))}
        config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=11,column=2,customIcon='folder-blue',decorations={'enabled':True,'selected':dict(image=str(fixture/'icon.svg'),rotation=45,offsetX=4,offsetY=-5)})]
        return config

    def test_read_only_defaults_and_no_loss_on_save(self):
        config=b.load()
        for key in ('decorations','carouselRotateIcons','circularBackgroundShape'):config['appearance'].pop(key)
        config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=11,column=2)]
        b.write_config(config);before=(b.ROOT/'config.json').read_bytes();loaded=b.load()
        self.assertEqual((b.ROOT/'config.json').read_bytes(),before)
        self.assertEqual(loaded['pages'],config['pages']);self.assertEqual(loaded['behavior'],config['behavior'])
        self.assertEqual(loaded['appearance']['decorations'],{});self.assertFalse(loaded['appearance']['carouselRotateIcons']);self.assertEqual(loaded['appearance']['circularBackgroundShape'],'disc')
        loaded['appearance'].update(circularBackgroundShape='ring',carouselRotateIcons=True);b.handle(dict(action='save',config=loaded))
        self.assertEqual(b.load(),loaded);self.assertTrue(any(p.read_bytes()==before for p in b.ROOT.glob('config.json.bak.*')))

    def test_managed_assets_do_not_replace_app_icon_or_coordinates(self):
        config=self.decorated();saved=b.handle(dict(action='save',config=config))['config']
        self.assertEqual(saved['pages'][0]['items'][0]['customIcon'],'folder-blue')
        self.assertEqual(saved['pages'][0]['items'][0]['row'],11)
        refs=[owner[key] for owner,key in b.decorations.asset_refs(saved)]
        self.assertEqual(len(set(refs)),2)
        for ref in refs:self.assertTrue((b.ROOT/ref).is_file());b.backup_archive.checked_icon(ref,(b.ROOT/ref).read_bytes())
        self.assertEqual(b.load(),saved)

    def test_invalid_decorations_rejected_without_writing_config(self):
        config=b.load();before=(b.ROOT/'config.json').read_bytes()
        invalids=[None,[],{'unknown':{}},{'enabled':1},{'running':None},{'selected':{'image':'https://example.com/a.png'}},{'selected':{'image':'/tmp/image.jpg'}},{'hovered':{'scale':0}},{'hovered':{'scale':4}},{'hovered':{'opacity':2}},{'hovered':{'offsetX':257}},{'center':{'rotation':361}},{'center':{'spin':1}},{'center':{'colorMode':'red'}},{'center':{'spinSpeed':float('nan')}},{'center':{'spinSpeed':float('inf')}},{'center':{'spinSpeed':True}}]
        for invalid in invalids:
            for per_item in (False,True):
                value=copy.deepcopy(config)
                if per_item:value['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=0,column=0,decorations=invalid)]
                else:value['appearance']['decorations']=invalid
                with self.subTest(invalid=invalid,per_item=per_item),self.assertRaises(ValueError):b.handle(dict(action='save',config=value))
                self.assertEqual((b.ROOT/'config.json').read_bytes(),before)

    def test_archive_restores_all_decorations_without_changing_application_icons(self):
        config=self.decorated();config['pages'][0]['items'][0]['decorations']['enabled']=False
        saved=b.handle(dict(action='save',config=config))['config'];path=b.ROOT/'backup.zip'
        b.handle(dict(action='archive-export',config=dict(path=str(path))))
        preview=b.handle(dict(action='archive-preview',config=dict(path=str(path))))['archive'];self.assertEqual(preview['icons'],2)
        for asset in (b.ROOT/'icons').iterdir():asset.unlink()
        with patch.object(b.launching,'spawn') as spawn:
            restored=b.handle(dict(action='archive-import',config=dict(path=str(path),fingerprint=preview['fingerprint'])))['config']
        spawn.assert_not_called();self.assertEqual(restored,saved)
        for owner,key in b.decorations.asset_refs(restored):self.assertTrue((b.ROOT/owner[key]).is_file())

    def test_missing_or_nonportable_archive_asset_is_rejected(self):
        config=b.load();before=(b.ROOT/'config.json').read_bytes()
        for ref in ('icons/'+'0'*64+'.svg','/tmp/missing.svg'):
            incoming=copy.deepcopy(config);incoming['appearance']['decorations']={'hovered':dict(image=ref)}
            path=b.ROOT/'bad.zip'
            with zipfile.ZipFile(path,'w') as archive:
                archive.writestr('config.json',json.dumps(incoming));archive.writestr('metadata.json',json.dumps(dict(formatVersion=1,appVersion='0.5.1',createdAt='2026-12-19T00:00:00+00:00')))
            with self.assertRaises(ValueError):b.handle(dict(action='archive-preview',config=dict(path=str(path))))
            self.assertEqual((b.ROOT/'config.json').read_bytes(),before)

    def test_unsafe_svg_not_imported_as_decoration(self):
        config=b.load();before=(b.ROOT/'config.json').read_bytes();path=Path(self.temp.name)/'unsafe.svg'
        path.write_text('<svg xmlns="http://www.w3.org/2000/svg"><image href="file:///etc/passwd"/></svg>')
        config['appearance']['decorations']={'hovered':dict(image=str(path))}
        with self.assertRaises(ValueError):b.handle(dict(action='save',config=config))
        self.assertEqual((b.ROOT/'config.json').read_bytes(),before)

    def test_failed_archive_save_rolls_back_json_and_decoration_assets(self):
        current=b.load();before=(b.ROOT/'config.json').read_bytes();data=(Path(__file__).with_name('fixtures')/'icon.svg').read_bytes();ref='icons/'+hashlib.sha256(data).hexdigest()+'.svg'
        config=copy.deepcopy(current);config['appearance']['decorations']={'hovered':dict(image=ref)};path=b.ROOT/'incoming.zip'
        with zipfile.ZipFile(path,'w') as archive:
            archive.writestr('config.json',json.dumps(config));archive.writestr('metadata.json',json.dumps(dict(formatVersion=1,appVersion='0.5.1',createdAt='2026-12-19T00:00:00+00:00')));archive.writestr(ref,data)
        api=b.archive_api();preview=b.backup_archive.preview(path,api)
        def fail(request):b.atomic(b.ROOT/'config.json','{}');raise OSError('simulated save failure')
        api.handle=fail
        with self.assertRaises(OSError):b.backup_archive.apply(path,preview['fingerprint'],api)
        self.assertEqual((b.ROOT/'config.json').read_bytes(),before);self.assertFalse((b.ROOT/ref).exists())

    def test_reinstallation_preserves_decorations_assets_and_keys(self):
        from test_installation import InstallationTests
        saved=b.handle(dict(action='save',config=self.decorated()))['config'];assets={owner[key]:(b.ROOT/owner[key]).read_bytes() for owner,key in b.decorations.asset_refs(saved)}
        for _ in range(2):
            result=InstallationTests.run_install(self);self.assertEqual(result.returncode,0,result.stderr)
            self.assertEqual(b.load(),saved)
            for ref,data in assets.items():self.assertEqual((b.ROOT/ref).read_bytes(),data)
