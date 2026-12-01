import copy
import subprocess
import unittest
from unittest.mock import patch
import test_backend as baseline
b=baseline.b
from test_v02 import runtime

class V051Tests(unittest.TestCase):
    setUp=baseline.BackendTests.setUp

    def test_border_toggle_preserves_width_color_legacy_indicators_and_pins(self):
        config=b.load();config['appearance'].update(borderWidth=4,borderColor='#123456',borderVisible=False,runningLength=45,runningThickness=5)
        config['pages'][0]['items']=[dict(kind='folder',name='kept',path='/tmp',row=11,column=2)]
        b.handle(dict(action='save',config=config));restored=b.load()
        self.assertFalse(restored['appearance']['borderVisible']);self.assertEqual(restored['appearance']['borderWidth'],4)
        self.assertEqual(restored['appearance']['borderColor'],'#123456');self.assertEqual(restored['appearance']['runningLength'],45)
        restored['appearance']['borderVisible']=True;b.handle(dict(action='save',config=restored))
        self.assertEqual(b.load()['pages'],config['pages']);self.assertEqual(b.load()['appearance']['runningThickness'],5)
        for key,value in (('borderVisible',1),('borderColor','red')):
            invalid=copy.deepcopy(restored);invalid['appearance'][key]=value
            with self.assertRaises(ValueError):b.validate(invalid)

    def test_lua_settings_activation_can_repeat_and_confirms_exact_client(self):
        client=dict(pid=123,title=runtime.SETTINGS_TITLE,address='0xab12',mapped=True)
        for _ in range(3):
            with patch.object(runtime,'logger'),patch.object(runtime,'metadata',return_value={'quickshellPid':123}),patch.object(runtime,'lock_held',return_value=True),patch.object(runtime,'hypr_json',side_effect=[[client],{'address':'0xab12'}]),patch.object(runtime.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'ok\n','')) as run:
                runtime.focus_settings('repeat',using_lua=True)
                self.assertEqual(run.call_args.args[0],['hyprctl','dispatch','hl.dsp.focus({ window = "address:0xab12" })'])

    def test_settings_ipc_propagates_native_dialect_without_changing_key(self):
        with patch.object(runtime,'logger'),patch.object(runtime,'active_root',return_value=runtime.ROOT),patch.object(runtime.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'{"visible":true,"usingLua":true}','')),patch.object(runtime,'focus_settings') as focus,patch('builtins.print'):
            self.assertEqual(runtime.send_ipc('settings'),0)
            self.assertTrue(focus.call_args.kwargs['using_lua'])
        self.assertEqual(b.DEFAULT['behavior']['settingsKey'],'SUPER + ALT + F10')
