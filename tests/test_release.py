"""Stable release migration, localization, ownership and shipped-file contracts."""
import copy
import json
from pathlib import Path
import re
import subprocess
import unittest
from unittest.mock import patch
import test_backend as baseline
from test_v02 import runtime
import localization
b=baseline.b
PROJECT=Path(__file__).parents[1]


class StableReleaseTests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def legacy(self):
        value=copy.deepcopy(b.DEFAULT)
        value['appearance'].update(displayMode='circular',carouselLoop=True,modeStyles={'circular':{'circularRows':4}},cellSize=72,blockSpacing=66)
        value['pages'][0]['name']='Моя сторінка'
        value['pages'][0]['items']=[dict(kind='command',name='My command',command='true',repeatCommand='true',row=11,column=2,decorations={'enabled':True,'selected':{'opacity':0.6}},customIcon='folder')]
        value['pages'][0]['separators']=[dict(id='header',kind='separator',position=3,displayMode='lineText',text='МОЇ ПРОЄКТИ',autoColor=True,length=100,opacity=0.4)]
        value['stylePresets']=[dict(id='saved',name='My style',appearance=copy.deepcopy(value['appearance']))]
        return value

    def test_migration_preserves_every_nonexperimental_field(self):
        value=self.legacy();original=copy.deepcopy(value);saved=b.validate(value)
        self.assertEqual(value,original)
        self.assertEqual(saved['pages'],value['pages'])
        self.assertEqual(saved['behavior'],value['behavior'])
        for source,target in ((value['appearance'],saved['appearance']),(value['stylePresets'][0]['appearance'],saved['stylePresets'][0]['appearance'])):
            for key in source.keys()-b.config_migration.RETIRED:self.assertEqual(target[key],source[key])
            self.assertFalse(b.config_migration.RETIRED & target.keys())

    def test_invalid_migration_never_writes_or_backs_up(self):
        value=self.legacy();value['appearance']['columns']=0;b.write_config(value)
        raw=(b.ROOT/'config.json').read_bytes()
        with self.assertRaises(ValueError):b.load()
        self.assertEqual((b.ROOT/'config.json').read_bytes(),raw)
        self.assertEqual(list(b.ROOT.glob('config.json.bak.*')),[])

    def test_backup_failure_leaves_original_untouched(self):
        b.write_config(self.legacy());raw=(b.ROOT/'config.json').read_bytes()
        with patch.object(b,'backup',side_effect=OSError('disk full')),self.assertRaises(OSError):b.load()
        self.assertEqual((b.ROOT/'config.json').read_bytes(),raw)

    def test_retired_fields_do_not_hide_unknown_fields(self):
        value=self.legacy();value['appearance']['unknownOption']=True
        with self.assertRaises(ValueError):b.validate(value)

    def test_languages_validate_roundtrip_without_changing_user_names(self):
        value=b.validate(self.legacy());pages=copy.deepcopy(value['pages'])
        for language in ('auto','en','uk'):
            value['behavior']['language']=language;b.handle(dict(action='save',config=value))
            self.assertEqual(b.load()['pages'],pages)
            self.assertEqual(b.load()['behavior']['language'],language)
        for language in ('ru',None,True,[]):
            value['behavior']['language']=language
            with self.assertRaises(ValueError):b.validate(value)

    def test_system_locale_precedence(self):
        for env,expected in (({},'en'),({'LANG':'uk_UA.UTF-8'},'uk'),({'LANG':'uk_UA','LC_ALL':'C'},'en'),({'LANG':'en_US','LC_MESSAGES':'uk-UA'},'uk'),({'LANG':'ukrainian'},'en')):
            self.assertEqual(localization.system_language(env),expected)

    def test_catalogs_cover_every_ui_key_and_preserve_template_slots(self):
        en=localization.catalog('en');uk=localization.catalog('uk');self.assertEqual(en.keys(),uk.keys())
        for file in (PROJECT/'qml').glob('*.qml'):
            for key in re.findall(r'I18n.tr\(("(?:[^"\\]|\\.)*")\)',file.read_text()):self.assertIn(json.loads(key),en,file.name)
        for key in en:
            self.assertTrue(en[key]);self.assertTrue(uk[key]);slots=sorted(re.findall(r'\{\d+\}',key))
            self.assertEqual(slots,sorted(re.findall(r'\{\d+\}',en[key])),key)
            self.assertEqual(slots,sorted(re.findall(r'\{\d+\}',uk[key])),key)

    def test_error_translation_keeps_paths_and_names_opaque(self):
        path='/tmp/Налаштування #?%/{0}'
        self.assertEqual(localization.translate('Папка недоступна або немає дозволу на читання: '+path,'en'),'Folder unavailable or permission denied: '+path)
        self.assertEqual(localization.translate('Invalid columns','uk'),'Некоректне значення: columns')
        self.assertEqual(localization.translate('My user name','uk'),'My user name')

    def test_settings_activation_accepts_both_locales_and_exact_pid(self):
        for title in (runtime.SETTINGS_TITLE,'Omarchy Sidebar — Settings'):
            client=dict(pid=123,title=title,address='0xab12',mapped=True)
            with patch.object(runtime,'logger'),patch.object(runtime,'metadata',return_value={'quickshellPid':123}),patch.object(runtime,'lock_held',return_value=True),patch.object(runtime,'hypr_json',side_effect=[[client],{'address':'0xab12'}]),patch.object(runtime.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'ok\n','')):
                runtime.focus_settings('localized',using_lua=True)

    def test_stable_qml_contains_no_experimental_components(self):
        for file in (PROJECT/'qml').glob('*'):
            if file.suffix in ('.qml','.js'):
                self.assertNotRegex(file.read_text(),r'Carousel|circularRows|carouselUnit|displayModeSelector',file.name)

    def test_synthetic_errors_translate_without_mutating_error_store(self):
        message='[ТЕСТОВА ПОМИЛКА 3] Безпечна перевірка індикатора.'
        self.assertEqual(localization.translate(message,'en'),'[TEST ERROR 3] Safe indicator test.')
        long_message=message+'\nДовгий шлях: /папка #?%/файл.txt\nЦе штучне повідомлення; система та конфігурація не змінювалися.'
        translated=localization.translate(long_message,'en')
        self.assertIn('Long path: /папка #?%/file.txt',translated)
        self.assertTrue(translated.endswith('configuration were not changed.'))
