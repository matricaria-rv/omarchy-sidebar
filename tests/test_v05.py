import copy
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import warnings
import zipfile
import test_backend as baseline

b=baseline.b
archive=b.backup_archive


class V05Tests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def zipped(self,config=None,extras=None,metadata=None):
        path=Path(self.temp.name)/'копія #?%.zip'
        config=b.load() if config is None else config
        metadata=metadata or dict(formatVersion=1,appVersion='0.5.0',createdAt='2026-11-29T00:00:00+00:00')
        with zipfile.ZipFile(path,'w',zipfile.ZIP_DEFLATED) as z:
            z.writestr('config.json',json.dumps(config,ensure_ascii=False));z.writestr('metadata.json',json.dumps(metadata))
            for name,data in (extras or []):z.writestr(name,data)
        return path

    def apply_archive(self,path):
        info=archive.preview(path,b.archive_api())
        return archive.apply(path,info['fingerprint'],b.archive_api())

    def test_v04_defaults_preserve_data_and_backup(self):
        config=b.load()
        new=('blockSpacing','showRunning','runningAutoColor','runningLength','runningThickness','runningOpacity','runningColor')
        for key in new:config['appearance'].pop(key)
        for key in ('launchMode','rememberPage','startPageId'):config['behavior'].pop(key)
        config['appearance']['spacing']=21
        config['pages'][0]['items']=[dict(kind='command',name='kept',command='true',row=11,column=2,windowClass='MyApp')]
        b.write_config(config);old=(b.ROOT/'config.json').read_bytes()
        migrated=b.load();self.assertEqual(migrated['appearance']['blockSpacing'],48);self.assertEqual(migrated['appearance']['spacing'],21)
        self.assertEqual(migrated['pages'],config['pages']);self.assertEqual(migrated['behavior']['launchMode'],'focus-shift')
        self.assertEqual((b.ROOT/'config.json').read_bytes(),old)
        b.handle(dict(action='save',config=migrated))
        self.assertTrue(any(p.read_bytes()==old for p in b.ROOT.glob('config.json.bak.*')))

    def test_multiple_pages_text_properties_and_coordinates_roundtrip(self):
        config=b.load();page=copy.deepcopy(config['pages'][0]);page.update(id='work',name='Робота')
        page['items']=[dict(kind='folder',name='Папка',path='/tmp',row=9,column=2,windowClass='org.files')]
        page['separators']=[dict(id='stable',kind='separator',position=3,displayMode='lineText',text='ПРОЄКТИ #?%',fontSize=14,bold=True,textAlign='center',textGap=6,textColorRole='foreground',textColor='#abcdef',textOpacity=0.8,color='#123456',autoColor=False,opacity=0.25,length=70,thickness=2,offset=4)]
        config['pages'].append(page);config['behavior']['startPageId']='work'
        saved=b.handle(dict(action='save',config=config))['config']
        self.assertEqual(saved['pages'][1],page);self.assertEqual(b.load(),saved)
        self.assertEqual(b.last_page(saved),'work')
        b.handle(dict(action='page-state',config={'pageId':'main'}));self.assertEqual(b.last_page(saved),'main')
        saved['behavior']['rememberPage']=False;b.handle(dict(action='save',config=saved))
        before=(b.ROOT/'session.json').read_bytes();b.handle(dict(action='page-state',config={'pageId':'work'}))
        self.assertEqual((b.ROOT/'session.json').read_bytes(),before)
        with self.assertRaises(ValueError):b.handle(dict(action='page-state',config={'pageId':'deleted'}))

    def test_invalid_page_text_indicator_and_window_fields(self):
        for mutate in (
            lambda c:c['pages'].clear(),lambda c:c['pages'].append(copy.deepcopy(c['pages'][0])),
            lambda c:c['appearance'].update(blockSpacing=129),lambda c:c['appearance'].update(runningOpacity=-1),
            lambda c:c['appearance'].update(runningAutoColor=False,runningColor=''),
            lambda c:c['behavior'].update(startPageId='missing'),lambda c:c['behavior'].update(launchMode='title-match'),
            lambda c:c['pages'][0].update(name=''),
            lambda c:c['pages'][0].update(items=[dict(kind='command',name='bad',command='true',row=0,column=0,windowClass='bad\0class')]),
            lambda c:c['pages'][0].update(separators=[dict(kind='separator',text='x'*257)]),
            lambda c:c['pages'][0].update(separators=[dict(kind='separator',displayMode='unknown')]),
            lambda c:c['pages'][0].update(separators=[dict(kind='separator',textOpacity=2)]),
            lambda c:c['pages'][0].update(separators=[dict(kind='separator',textColorRole='custom',textColor='')]),
        ):
            config=copy.deepcopy(b.DEFAULT);mutate(config)
            with self.subTest(config=config),self.assertRaises(ValueError):b.validate(config)

    def test_export_portable_icon_metadata_and_no_environment_or_logs(self):
        config=b.load();data=Path(__file__).with_name('fixtures').joinpath('icon.png').read_bytes()
        source=Path(self.temp.name)/'іконка #?%.png';source.write_bytes(data)
        config['pages'][0]['items']=[dict(kind='command',name='kept',command='echo example',row=2,column=2,customIcon=source.as_uri())]
        b.write_config(config);path=Path(self.temp.name)/'export.zip'
        with patch.dict(os.environ,API_TOKEN='DO_NOT_EXPORT_THIS_SECRET'):
            b.handle(dict(action='archive-export',config={'path':path.as_uri(),'includeCommands':True}))
        with zipfile.ZipFile(path) as z:
            self.assertEqual(set(z.namelist()),{'config.json','metadata.json','icons/'+hashlib.sha256(data).hexdigest()+'.png'})
            self.assertNotIn(b'DO_NOT_EXPORT_THIS_SECRET',b''.join(z.read(n) for n in z.namelist()))
        info=archive.preview(path,b.archive_api());self.assertEqual(info['commands'],1);self.assertEqual(info['icons'],1)
        source.unlink();self.apply_archive(path)
        item=b.load()['pages'][0]['items'][0];self.assertEqual(item['command'],'echo example');self.assertEqual(item['row'],2)
        self.assertTrue((b.ROOT/item['customIcon']).is_file())
        self.assertEqual(stat.S_IMODE((b.ROOT/item['customIcon']).stat().st_mode),0o600)

    def test_import_keeps_missing_resources_and_current_keys_on_conflict(self):
        current=b.load();(b.ROOT/'installed').write_text('managed')
        incoming=copy.deepcopy(current);incoming['behavior'].update(toggleKey='SUPER + Z',settingsKey='SUPER + F10')
        incoming['pages'][0]['items']=[dict(kind='folder',name='missing',path=str(Path(self.temp.name)/'not-there'),row=1,column=2),dict(kind='desktop',name='missing app',desktopId='missing-app-123',row=2,column=2)]
        path=self.zipped(incoming)
        with patch.object(b,'check_conflicts',side_effect=RuntimeError('Shortcut conflict')),patch.object(b,'launch_command') as launch:
            result=self.apply_archive(path)
        self.assertTrue(result['notice']);self.assertEqual(result['config']['pages'][0]['items'],incoming['pages'][0]['items'])
        self.assertEqual(result['config']['behavior']['toggleKey'],current['behavior']['toggleKey']);launch.assert_not_called()
        self.assertIn(incoming['pages'][0]['items'][0]['path'],result['unavailableFolders'])

    def test_reject_traversal_absolute_symlink_special_unknown_and_duplicate(self):
        names=['../escape','/tmp/escape','icons/../escape','icons\\escape','icons/a\nb','script.sh','icons//bad']
        for name in names:
            path=self.zipped(extras=[(name,b'bad')]);before=(b.ROOT/'config.json').read_bytes()
            with self.subTest(name=name),self.assertRaises(ValueError):archive.preview(path,b.archive_api())
            self.assertEqual((b.ROOT/'config.json').read_bytes(),before)
        for mode in (stat.S_IFLNK,stat.S_IFCHR):
            member=zipfile.ZipInfo('icons/'+'a'*64+'.png');member.create_system=3;member.external_attr=(mode|0o777)<<16
            with self.assertRaises(ValueError):archive.preview(self.zipped(extras=[(member,b'/etc/passwd')]),b.archive_api())
        with warnings.catch_warnings():
            warnings.simplefilter('ignore')
            with self.assertRaises(ValueError):archive.preview(self.zipped(extras=[('config.json',b'{}')]),b.archive_api())

    def test_reject_corrupt_archive_metadata_icon_and_size_limits(self):
        path=Path(self.temp.name)/'bad.zip';path.write_bytes(b'broken')
        with self.assertRaises(ValueError):archive.preview(path,b.archive_api())
        with self.assertRaises(ValueError):archive.preview(self.zipped(metadata={'formatVersion':99}),b.archive_api())
        with self.assertRaises(ValueError):archive.preview(self.zipped(metadata=dict(formatVersion=1,appVersion='0.5.0',createdAt='2026-11-29',padding='x'*65537)),b.archive_api())
        with self.assertRaises(ValueError):archive.preview(self.zipped(extras=[('icons/'+'a'*64+'.png',b'bad')]),b.archive_api())
        path=self.zipped()
        with patch.object(archive,'MAX_ARCHIVE',32),self.assertRaises(ValueError):archive.preview(path,b.archive_api())
        with patch.object(archive,'MAX_TOTAL',32),self.assertRaises(ValueError):archive.preview(path,b.archive_api())
        config=b.load();config['pages'][0]['items']=[dict(kind='folder',name='bad',path='/tmp',row=0,column=0,customIcon='icons/'+'0'*64+'.png')]
        with self.assertRaises(ValueError):archive.preview(self.zipped(config),b.archive_api())

    def test_changed_archive_cannot_apply_and_failed_save_rolls_back_assets_and_json(self):
        b.load();path=self.zipped();info=archive.preview(path,b.archive_api());before=(b.ROOT/'config.json').read_bytes()
        with zipfile.ZipFile(path,'a') as z:z.comment=b'changed'
        with self.assertRaises(ValueError):archive.apply(path,info['fingerprint'],b.archive_api())
        data=Path(__file__).with_name('fixtures').joinpath('icon.png').read_bytes();name='icons/'+hashlib.sha256(data).hexdigest()+'.png'
        incoming=b.load();incoming['pages'][0]['items']=[dict(kind='folder',name='new',path='/tmp',row=3,column=1,customIcon=name)]
        path=self.zipped(incoming,[(name,data)]);api=b.archive_api()
        def fail(request):
            b.atomic(b.ROOT/'config.json','{}');raise OSError('simulated interrupted commit')
        api.handle=fail
        with self.assertRaises(OSError):archive.apply(path,archive.preview(path,api)['fingerprint'],api)
        self.assertEqual((b.ROOT/'config.json').read_bytes(),before);self.assertFalse((b.ROOT/name).exists())
        self.assertFalse(list(b.ROOT.glob('.import-*')))

    def test_diagnostics_are_bounded_filtered_and_do_not_export_secrets(self):
        b.load();root=b.diagnostics.state_root();root.mkdir(parents=True,exist_ok=True)
        text='2026-11-29 12:00:00,000 WARN arbitrary SECRET_API_TOKEN_123\n'
        text+='2026-11-29 12:00:01,000 INFO launch accepted pid=12 command=[SECRET_COMMAND] stderr=SECRET_STDERR\n'
        (root/'runtime.log').write_text(text*600)
        rows=b.diagnostics.safe_log();self.assertLessEqual(len(rows),200)
        self.assertNotIn('SECRET',json.dumps(rows));self.assertIn('launch accepted',json.dumps(rows))
        with patch.object(b.diagnostics.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'v0.5.0','SECRET_ENV')):
            report=b.handle(dict(action='diagnostics',config=None))['diagnostics']
        self.assertNotIn('SECRET',json.dumps(report));self.assertEqual(report['version'],b.diagnostics.VERSION)
        path=Path(self.temp.name)/'safe.txt';b.handle(dict(action='save-log',config={'path':str(path)}))
        self.assertNotIn('SECRET',path.read_text());self.assertLessEqual(len(path.read_text().splitlines()),500)
        for action in ('archive-export','save-log'):
            with self.subTest(action=action),self.assertRaises(ValueError):b.handle(dict(action=action,config={'path':str(b.ROOT/'config.json')}))

    def test_scheduled_restart_uses_independent_unit_and_existing_runtime(self):
        import runtime
        with patch.object(runtime,'systemd_available',return_value=True),patch.object(runtime.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'','')) as run,patch.object(runtime,'logger'):
            runtime.schedule_restart()
        command=run.call_args.args[0]
        self.assertIn('--on-active=1s',command);self.assertEqual(command[-1],'restart');self.assertTrue(any(a.startswith('--unit=omarchy-sidebar-restart-') for a in command))

    def test_backend_protocol_burst_is_responsive_and_reaps_completed_children(self):
        import sys
        import time
        b.load();environment=dict(os.environ,XDG_CONFIG_HOME=str(self.config),OMARCHY_SIDEBAR_SERVICE='0')
        worker=subprocess.Popen([sys.executable,str(Path(b.__file__))],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True,env=environment)
        self.addCleanup(lambda: worker.poll() is None and worker.kill())
        try:
            for index in range(150):
                request=dict(action='launch',config=dict(kind='command',command='true')) if index<12 else dict(action='load')
                worker.stdin.write(json.dumps(request)+'\n');worker.stdin.flush()
                response=json.loads(worker.stdout.readline());self.assertNotIn('error',response)
                self.assertIn('config',response)
            time.sleep(0.1)
            # Every completed direct child must have been waited on by the watcher.
            children=Path('/proc')/str(worker.pid)/'task'/str(worker.pid)/'children'
            if children.exists(): self.assertEqual(children.read_text().strip(),'')
            worker.stdin.close();self.assertEqual(worker.wait(timeout=3),0)
        finally:
            if worker.poll() is None: worker.kill();worker.wait()
            worker.stdout.close()

    def test_archive_rejects_external_svg_and_unbounded_metadata(self):
        data=b'<svg xmlns="http://www.w3.org/2000/svg"><image href="file:///etc/passwd"/></svg>'
        name='icons/'+hashlib.sha256(data).hexdigest()+'.svg'
        with self.assertRaises(ValueError):archive.preview(self.zipped(extras=[(name,data)]),b.archive_api())
        path=self.zipped()
        with zipfile.ZipFile(path,'a') as z:z.writestr('unrecognized.txt',b'bad')
        with self.assertRaises(ValueError):self.apply_archive(path)

    def test_reject_special_input_compression_and_utf16_dtd(self):
        pipe=Path(self.temp.name)/'input.zip';os.mkfifo(pipe)
        with self.assertRaises(ValueError):archive.preview(pipe,b.archive_api())
        data='<!DOCTYPE svg [<!ENTITY example "test">]><svg xmlns="http://www.w3.org/2000/svg"/>'.encode('utf-16')
        name='icons/'+hashlib.sha256(data).hexdigest()+'.svg'
        with self.assertRaises(ValueError):archive.checked_icon(name,data)
        path=self.zipped()
        with zipfile.ZipFile(path,'a',compression=zipfile.ZIP_BZIP2) as z:z.writestr('extra',b'data')
        with self.assertRaises(ValueError):archive.preview(path,b.archive_api())

    def test_corrupt_session_and_config_do_not_break_diagnostics_or_overwrite_data(self):
        b.load();(b.ROOT/'session.json').write_text('{"pageId": []}')
        self.assertEqual(b.handle(dict(action='load'))['lastPageId'],'main')
        (b.ROOT/'config.json').write_text('{broken')
        with patch.object(b.diagnostics.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'0.5.0','')):
            report=b.diagnostics.report(b.archive_api())
        self.assertIn('некоректна',report['configState']);self.assertEqual((b.ROOT/'config.json').read_text(),'{broken')

    def test_reinstallation_preserves_multiple_pages_assets_and_keys(self):
        from test_installation import InstallationTests
        config=b.load();config['appearance'].update(blockSpacing=96,spacing=19)
        icon=b.import_icon(str(Path(__file__).with_name('fixtures')/'icon.png'))
        config['pages'].append(dict(id='work',name='Робота',items=[dict(kind='command',name='kept',command='true',row=8,column=2,customIcon=icon,windowClass='TestApp')],separators=[dict(id='text-line',kind='separator',position=6,displayMode='lineText',text='Робота',textColorRole='accent')]))
        config['behavior']['startPageId']='work';b.handle(dict(action='save',config=config));saved=b.load();asset=(b.ROOT/icon).read_bytes()
        for _ in range(2):
            result=InstallationTests.run_install(self)
            self.assertEqual(result.returncode,0,result.stderr)
            self.assertEqual(b.load(),saved);self.assertEqual((b.ROOT/icon).read_bytes(),asset)

    def test_command_export_requires_explicit_consent(self):
        config=b.load();config['pages'][0]['items']=[dict(kind='command',name='private',command='echo user-supplied-value',row=0,column=0)];b.write_config(config)
        target=Path(self.temp.name)/'consent.zip'
        with self.assertRaises(ValueError):b.handle(dict(action='archive-export',config={'path':str(target)}))
        self.assertFalse(target.exists())
        b.handle(dict(action='archive-export',config={'path':str(target),'includeCommands':True}))
        self.assertTrue(target.exists())

    def test_diagnostics_do_not_report_missing_bindings_as_working_integration(self):
        b.load();(b.ROOT/'installed').write_text('managed')
        with patch.object(b,'read_bindings',return_value=[]),patch.object(b.diagnostics.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'0.5.0','')):
            report=b.diagnostics.report(b.archive_api())
        self.assertIn('активної пари прив’язок немає',report['integration'])
