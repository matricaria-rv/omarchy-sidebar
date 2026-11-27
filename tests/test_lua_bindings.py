"""Lua callback IDs are opaque: ownership needs managed-file provenance."""
import copy
import json
import os
from pathlib import Path
import subprocess
import shutil
import unittest
from unittest.mock import patch

import test_backend as baseline
b = baseline.b
PROJECT = Path(__file__).parents[1]
FIXTURE = PROJECT/'tests/fixtures/hyprland-0.56.2-sidebar-binds.json'


class LuaBindingTests(unittest.TestCase):
    def setUp(self):
        baseline.BackendTests.setUp(self)
        home = patch.dict(os.environ, HOME=self.temp.name)
        home.start(); self.addCleanup(home.stop)
        self.binds = json.loads(FIXTURE.read_text())
        self.main = self.config/'hypr/hyprland.lua'
        self.main.parent.mkdir(parents=True)
        self.main.write_text('-- personal configuration\n')
        self.config_data = copy.deepcopy(b.DEFAULT)
        self.config_data['behavior'].update(toggleKey='SUPER + ALT + Z', settingsKey='SUPER + ALT + SHIFT + Z')
        self.config_data['appearance'].update(iconSize=64, spacing=4, radius=12, opacity=0.7)
        self.config_data['pages'][0]['items'] = [dict(kind='command',name='kept',command='true',row=4,column=1)]
        b.write_config(self.config_data)
        b.integrate(self.config_data, check=False)
        self.generated = b.ROOT/'hyprland.lua'
        # This is the exact legacy file format produced by v0.1/v0.2 before this fix.
        content = '\n'.join(f'o.bind({json.dumps(self.config_data["behavior"][key])}, "Omarchy Sidebar", '
                            f'{json.dumps(b.shlex_command(str(Path.home()/".local/bin/omarchy-sidebar"), action))})'
                            for key, action in (('toggleKey','toggle'),('settingsKey','settings')))
        content += '\no.launch_on_start('+json.dumps(b.shlex_command(str(Path.home()/'.local/bin/omarchy-sidebar'), 'start'))+')\n'
        self.generated.write_text(content)
        self.files = [self.main, self.generated, b.ROOT/'config.json', b.ROOT/'installed']

    def snapshot(self):
        return {p:p.read_bytes() for p in self.files}

    def test_actual_legacy_lua_pair_passes_without_modifying_files(self):
        before = self.snapshot()
        self.assertEqual(set(b.managed_lua_records()), {(72,'Z'),(73,'Z')})
        b.check_conflicts(self.config_data, self.binds)
        self.assertEqual(len(b.verified_lua_bindings(self.binds)), 2)
        self.assertEqual(before, self.snapshot())

    def test_callback_ids_are_neither_identity_nor_command(self):
        for binding, arg in zip(self.binds, ('10001','77777')): binding['arg'] = arg
        b.check_conflicts(self.config_data, self.binds)
        foreign = copy.deepcopy(self.binds[0]); foreign.update(modmask=64,key='F12',arg='23')
        proposed = copy.deepcopy(self.config_data); proposed['behavior']['toggleKey']='SUPER + F12'
        with self.assertRaises(RuntimeError): b.check_conflicts(proposed,self.binds+[foreign])

    def test_description_and_ids_without_provenance_are_not_ownership(self):
        (b.ROOT/'installed').unlink()
        before = {p:p.read_bytes() for p in self.files if p.exists()}
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data, self.binds)
        self.assertFalse(b.owned_binding(self.binds[0]))
        self.assertEqual(before, {p:p.read_bytes() for p in self.files if p.exists()})

    def test_source_include_must_point_to_our_generated_file(self):
        self.main.write_text('-- BEGIN omarchy-sidebar\ndofile("/unrelated/hyprland.lua")\n-- END omarchy-sidebar\n')
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data, self.binds)

    def test_missing_source_file_or_include_is_not_ownership(self):
        for path in (self.main,self.generated):
            original=path.read_bytes(); path.unlink()
            with self.subTest(path=path), self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds)
            path.write_bytes(original)

    def test_record_must_match_stored_keys_and_exact_launch_action(self):
        original=self.generated.read_text()
        variants=[original.replace('SUPER + ALT + Z','SUPER + ALT + X'),
                  original.replace('omarchy-sidebar toggle','omarchy-sidebar settings'),
                  original.replace(str(Path(self.temp.name)/'.local/bin/omarchy-sidebar'),'/unrelated/omarchy-sidebar'),
                  original.replace('Omarchy Sidebar','Other Application')]
        for text in variants:
            self.generated.write_text(text)
            with self.subTest(text=text), self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds)
        self.generated.write_text(original)

    def test_modified_generated_lua_is_not_executed_or_trusted(self):
        marker=Path(self.temp.name)/'must-not-exist'
        with self.generated.open('a') as stream:
            stream.write('os.execute("touch '+str(marker)+'")\n')
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds)
        self.assertFalse(marker.exists())

    def test_duplicate_lua_bindings_fail_closed_even_with_identical_description(self):
        duplicate=copy.deepcopy(self.binds[0]); duplicate['arg']='999'
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds+[duplicate])
        duplicate.update(dispatcher='exec',arg='third-party-app')
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds+[duplicate])

    def test_partial_active_pair_or_altered_flags_is_insufficient(self):
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds[:1])
        for update in (dict(release=True),dict(submap='resize'),dict(keycode=52),dict(submap_universal='true')):
            changed=copy.deepcopy(self.binds);changed[0].update(update)
            with self.subTest(update=update), self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,changed)

    def test_foreign_lua_with_same_description_on_another_key_is_a_conflict(self):
        foreign=copy.deepcopy(self.binds[0]);foreign.update(modmask=72,key='F12',arg='39')
        proposed=copy.deepcopy(self.config_data);proposed['behavior']['toggleKey']='SUPER + ALT + F12'
        with self.assertRaises(RuntimeError): b.check_conflicts(proposed,self.binds+[foreign])

    def test_ownership_uses_old_persisted_keys_when_user_requests_new_keys(self):
        proposed=copy.deepcopy(self.config_data)
        proposed['behavior'].update(toggleKey='SUPER + ALT + SHIFT + Z',settingsKey='SUPER + ALT + Z')
        b.check_conflicts(proposed,self.binds)
        self.assertEqual(b.load(),self.config_data)

    def test_autostart_preference_is_not_part_of_callback_identity(self):
        self.config_data['behavior']['autostart']=False
        b.write_config(self.config_data)
        # The installed file still has its old autostart line until integration runs.
        b.check_conflicts(self.config_data,self.binds)

    def test_commented_out_include_or_bindings_are_not_provenance(self):
        original=self.main.read_text()
        self.main.write_text('--[=[\n'+original+'\n]=]\n')
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds)
        self.main.write_text(original)
        self.generated.write_text('--[[\n'+self.generated.read_text()+'\n]]\n')
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds)

    def test_action_labels_support_post_upgrade_detection(self):
        content=self.generated.read_text()
        for action, binding, key in zip(('toggle','settings'),self.binds,('toggleKey','settingsKey')):
            old=f'o.bind({json.dumps(self.config_data["behavior"][key])}, "Omarchy Sidebar",'
            new=f'o.bind({json.dumps(self.config_data["behavior"][key])}, {json.dumps(b.binding_description(action))},'
            content=content.replace(old,new)
            binding['description']=b.binding_description(action)
        self.generated.write_text(content)
        b.check_conflicts(self.config_data,self.binds)
        self.binds[0]['description']=b.binding_description('settings')
        with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data,self.binds)

    def test_native_registration_is_recognized_without_callback_id_identity(self):
        b.integrate(self.config_data, check=False)
        for action, binding in zip(('toggle', 'settings'), self.binds):
            binding['description'] = b.binding_description(action)
            binding['arg'] = '123456'
        self.assertIn('hl.bind(', self.generated.read_text())
        self.assertNotIn('o.bind(', self.generated.read_text())
        b.check_conflicts(self.config_data, self.binds)
        original = self.generated.read_text()
        for modified in (original.replace('hl.dsp.exec_cmd', 'hl.dsp.other'),
                         original.replace('description = ', 'locked = true, description = ')):
            self.generated.write_text(modified)
            with self.assertRaises(RuntimeError): b.check_conflicts(self.config_data, self.binds)

    def test_f10_migration_persists_after_fresh_lua_load_and_reinstallation(self):
        if not shutil.which('lua'): self.skipTest('Lua interpreter required for persisted config execution')
        self.main.write_text(self.main.read_text() + '\nhl.bind("SUPER + ALT + F11", hl.dsp.exec_cmd("foreign-app"), {description="foreign"})\n')
        foreign = dict(modmask=72, key='F11', dispatcher='exec', arg='foreign-app')
        fake_bin = Path(self.temp.name)/'bin'; fake_bin.mkdir()
        live = Path(self.temp.name)/'live.json'; live.write_text(json.dumps(self.binds + [foreign]))
        # A fresh Lua state executes the persisted main/include, like a compositor restart.
        probe = Path(self.temp.name)/'probe.lua'
        probe.write_text('''hl = {dsp = {}}
function hl.dsp.exec_cmd(command) return {command = command} end
function hl.bind(keys, dispatcher, options)
    assert(type(dispatcher.command) == "string")
    io.write(keys .. "\\t" .. options.description .. "\\t" .. dispatcher.command .. "\\n")
end
o = {launch_on_start = function(command) end}
dofile(''' + json.dumps(str(self.main)) + ')\n')
        fake = fake_bin/'hyprctl'
        fake.write_text('''#!/usr/bin/python3
import json, subprocess, sys
from pathlib import Path
live = Path(''' + repr(str(live)) + ''')
args = sys.argv[1:]
if args == ['-j', 'binds']: print(live.read_text())
elif args == ['-j', 'getoption', 'input:kb_options']: print(json.dumps({'str':'grp:alt_shift_toggle'}))
elif args == ['reload']:
    result = subprocess.run(['lua', ''' + repr(str(probe)) + '''], check=True, capture_output=True, text=True)
    bindings = []
    for index, line in enumerate(result.stdout.splitlines()):
        keys, description, command = line.split('\\t')
        parts = keys.split(' + ')
        mask = sum({'SUPER':64,'ALT':8,'CTRL':4,'SHIFT':1}[part] for part in parts[:-1])
        if description == 'foreign':
            bindings.append(dict(modmask=mask,key=parts[-1],dispatcher='exec',arg=command))
        else:
            bindings.append(dict(modmask=mask,key=parts[-1],description=description,dispatcher='__lua',arg=str(index+100)))
    live.write_text(json.dumps(bindings))
    print('ok')
elif args != ['configerrors']: sys.exit(1)
''')
        fake.chmod(0o755)
        env = dict(os.environ, HOME=self.temp.name, XDG_CONFIG_HOME=str(self.config), PATH=str(fake_bin)+os.pathsep+os.environ['PATH'])
        expected = copy.deepcopy(self.config_data)
        expected['behavior']['settingsKey'] = 'SUPER + ALT + F10'
        commands = ([str(PROJECT/'install.sh'), '--toggle-key', 'SUPER + ALT + Z', '--settings-key', 'SUPER + ALT + F10'],
                    [str(PROJECT/'install.sh')])
        for command in commands:
            result = subprocess.run(command, env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(b.load(), expected)
            self.assertEqual(self.main.read_text().count('-- BEGIN omarchy-sidebar'), 1)
            self.assertIn('foreign-app', self.main.read_text())
            self.assertNotIn('SUPER + ALT + SHIFT + Z', self.generated.read_text())
            self.assertIn('hl.bind("SUPER + ALT + F10", hl.dsp.exec_cmd(', self.generated.read_text())
            self.assertNotIn('unbind', self.generated.read_text())
            current = json.loads(live.read_text())
            self.assertIn(foreign, current)
            self.assertEqual({(entry['modmask'], entry['key']) for entry in current}, {(72,'Z'),(72,'F10'),(72,'F11')})
            b.check_conflicts(expected, current)
            saved_json = (b.ROOT/'config.json').read_bytes()
            # Rebuild all bindings solely from files before the next installation.
            subprocess.run([str(fake), 'reload'], env=env, check=True, capture_output=True)
        self.assertEqual((b.ROOT/'config.json').read_bytes(), saved_json)
        self.assertTrue(list(b.ROOT.glob('config.json.bak.*')))

    def test_unproven_temporary_f10_callback_is_not_silently_replaced(self):
        proposed = copy.deepcopy(self.config_data)
        proposed['behavior']['settingsKey'] = 'SUPER + ALT + F10'
        temporary = dict(modmask=72, key='F10', dispatcher='__lua', arg='99', description='')
        before = self.snapshot()
        with self.assertRaises(RuntimeError): b.check_conflicts(proposed, self.binds+[temporary])
        self.assertEqual(self.snapshot(), before)

    def test_repeated_real_installer_with_lua_bindings_keeps_keys_pins_and_settings(self):
        fake_bin=Path(self.temp.name)/'bin';fake_bin.mkdir()
        live=Path(self.temp.name)/'live-binds.json';live.write_text(json.dumps(self.binds))
        fake_hyprctl=fake_bin/'hyprctl'
        # Model the compositor's IPC: callback refs/descriptions change after reload.
        source=f'''#!/usr/bin/python3
import json,sys
from pathlib import Path
live=Path({str(live)!r})
generated=Path({str(self.generated)!r})
args=sys.argv[1:]
if args == ['-j','binds']:
    print(live.read_text())
elif args == ['reload']:
    bindings=json.loads(live.read_text())
    tagged='org.omarchy.Sidebar/' in generated.read_text()
    for index, action in enumerate(('toggle','settings')):
        bindings[index]['description']='Omarchy Sidebar [org.omarchy.Sidebar/'+action+']' if tagged else 'Omarchy Sidebar'
        bindings[index]['arg']=str(int(bindings[index]['arg'])+100)
    live.write_text(json.dumps(bindings))
    print('ok')
elif args != ['configerrors']:
    sys.exit(1)
'''
        fake_hyprctl.write_text(source);fake_hyprctl.chmod(0o755)
        before=(b.ROOT/'config.json').read_bytes()
        env=dict(os.environ,HOME=self.temp.name,XDG_CONFIG_HOME=str(self.config),PATH=str(fake_bin)+os.pathsep+os.environ['PATH'])
        # Reproduce the user's workaround, then return to normal integrated updates.
        before_integration = self.generated.read_bytes()
        trial = subprocess.run([str(PROJECT/'install.sh'), '--no-integrate'], env=env,capture_output=True,text=True)
        self.assertEqual(trial.returncode, 0, trial.stderr)
        self.assertEqual(self.generated.read_bytes(), before_integration)
        self.assertEqual((b.ROOT/'config.json').read_bytes(), before)
        for attempt in range(2):
            result=subprocess.run([str(PROJECT/'install.sh')],env=env,capture_output=True,text=True)
            self.assertEqual(result.returncode,0,f'attempt {attempt}: {result.stderr}')
            self.assertEqual((b.ROOT/'config.json').read_bytes(),before)
            self.assertEqual(b.load(),self.config_data)
            self.assertEqual(self.main.read_text().count('-- BEGIN omarchy-sidebar'),1)
            self.assertEqual(self.main.read_text().count('-- personal configuration'),1)
            self.assertEqual(len(b.load()['pages'][0]['items']),1)
            self.assertEqual(b.load()['pages'][0]['items'][0]['row'],4)
        self.assertNotIn('unbind',self.generated.read_text())
        current=json.loads(live.read_text())
        self.assertEqual(current[0]['arg'],'223')
        b.check_conflicts(self.config_data,current)
        self.assertTrue(b.lua_binding_report(current)['pairVerified'])
