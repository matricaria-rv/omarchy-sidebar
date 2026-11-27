"""Trace IPC and focus the exact settings client without touching other windows."""
import copy
import ctypes
import ctypes.util
import json
import subprocess
import unittest
from unittest.mock import patch

from test_backend import b
from test_v02 import runtime


class SettingsIpcTests(unittest.TestCase):
    def test_every_cli_ipc_action_logs_request_and_result(self):
        for action in ('toggle', 'hide', 'status', 'settings'):
            with self.subTest(action=action), patch.object(runtime, 'logger') as logger, \
                    patch.object(runtime, 'active_root', return_value=runtime.ROOT), \
                    patch.object(runtime, 'focus_settings') as focus, patch('builtins.print'), \
                    patch.object(runtime.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, '{"visible":true}\n', '')):
                self.assertEqual(runtime.send_ipc(action), 0)
                messages = [call.args[0] for call in logger.return_value.info.call_args_list]
                self.assertTrue(any(message.startswith('ipc request=') for message in messages))
                self.assertTrue(any(message.startswith('ipc result ') for message in messages))
                self.assertEqual(focus.call_count, int(action == 'settings'))

    def test_failed_ipc_never_attempts_activation(self):
        with patch.object(runtime, 'logger'), patch.object(runtime, 'active_root', return_value=runtime.ROOT), \
                patch.object(runtime, 'focus_settings') as focus, patch('builtins.print'), \
                patch.object(runtime.subprocess, 'run', return_value=subprocess.CompletedProcess([], 7, '', 'No running instance')):
            self.assertEqual(runtime.send_ipc('settings'), 7)
            focus.assert_not_called()

    def test_timeout_and_window_rejection_are_logged_without_retry(self):
        for response in (subprocess.TimeoutExpired('qs', 5),
                         subprocess.CompletedProcess([], 0, '{"visible":false,"reason":"configuration not loaded"}', '')):
            with self.subTest(response=response), patch.object(runtime, 'logger') as logger, \
                    patch.object(runtime, 'active_root', return_value=runtime.ROOT), patch('builtins.print'), \
                    patch.object(runtime, 'focus_settings') as focus, patch.object(runtime.subprocess, 'run') as run:
                if isinstance(response, Exception): run.side_effect = response
                else: run.return_value = response
                with self.assertRaises((RuntimeError, subprocess.TimeoutExpired)): runtime.send_ipc('settings')
                self.assertEqual(run.call_count, 1)
                focus.assert_not_called()
                logger.return_value.exception.assert_called_once()

    def client(self, **overrides):
        return dict(dict(pid=123, title=runtime.SETTINGS_TITLE, address='0xab12', mapped=True,
                         workspace={'id': 7}), **overrides)

    def test_activation_follows_exact_address_on_another_workspace_after_mapping(self):
        commands = []
        def run(command, **kwargs):
            commands.append(command)
            return subprocess.CompletedProcess(command, 0, 'ok\n', '')
        unrelated = self.client(pid=999, address='0xdead')
        with patch.object(runtime, 'logger') as logger, patch.object(runtime, 'metadata', return_value={'quickshellPid': 123}), \
                patch.object(runtime, 'lock_held', return_value=True), patch.object(runtime.time, 'sleep'), \
                patch.object(runtime, 'hypr_json', side_effect=[[], [unrelated, self.client()], {}, {'address': '0xab12'}]), \
                patch.object(runtime.subprocess, 'run', side_effect=run):
            runtime.focus_settings('test')
            self.assertEqual(commands, [['hyprctl', 'dispatch', 'focuswindow', 'address:0xab12']])
            self.assertTrue(any('settings activated' in c.args[0] for c in logger.return_value.info.call_args_list))

    def test_no_window_or_wrong_pid_has_finite_discovery_budget(self):
        with patch.object(runtime, 'logger'), patch.object(runtime, 'metadata', return_value={'quickshellPid': 123}), \
                patch.object(runtime, 'lock_held', return_value=True), patch.object(runtime.time, 'sleep') as sleep, \
                patch.object(runtime, 'hypr_json', return_value=[self.client(pid=999)]) as query, \
                patch.object(runtime.subprocess, 'run') as dispatch:
            with self.assertRaisesRegex(RuntimeError, 'did not map'): runtime.focus_settings('test')
            self.assertEqual(query.call_count, 10)
            self.assertEqual(sleep.call_count, 9)
            dispatch.assert_not_called()

    def test_ambiguous_or_invalid_address_never_dispatches(self):
        for clients in ([self.client(), self.client(address='0xbeef')], [self.client(address='0xab;exit')]):
            with self.subTest(clients=clients), patch.object(runtime, 'logger'), \
                    patch.object(runtime, 'metadata', return_value={'quickshellPid': 123}), \
                    patch.object(runtime, 'lock_held', return_value=True), \
                    patch.object(runtime, 'hypr_json', return_value=clients), patch.object(runtime.subprocess, 'run') as dispatch:
                with self.assertRaises((RuntimeError, ValueError)): runtime.focus_settings('test')
                dispatch.assert_not_called()

    def test_dispatch_success_is_not_treated_as_confirmed_focus(self):
        with patch.object(runtime, 'logger'), patch.object(runtime, 'metadata', return_value={'quickshellPid': 123}), \
                patch.object(runtime, 'lock_held', return_value=True), patch.object(runtime.time, 'sleep'), \
                patch.object(runtime, 'hypr_json', side_effect=[[self.client()]] + [{'address': '0xother'}]*5), \
                patch.object(runtime.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, 'ok\n', '')):
            with self.assertRaisesRegex(RuntimeError, 'not confirmed'): runtime.focus_settings('test')

    def test_xkb_warning_identifies_only_affected_shortcuts(self):
        config = copy.deepcopy(b.DEFAULT)
        config['behavior'].update(toggleKey='SUPER + ALT + Z', settingsKey='SUPER + ALT + SHIFT + Z')
        warnings = b.keyboard_warnings(config, 'compose:caps,grp:alt_shift_toggle')
        self.assertEqual(len(warnings), 1)
        self.assertTrue(warnings[0].startswith(config['behavior']['settingsKey']+':'))
        self.assertEqual(b.keyboard_warnings(config, 'grp:alts_toggle'), [])
        self.assertEqual(b.keyboard_warnings(b.DEFAULT, 'grp:alt_shift_toggle'), [])

    def test_malformed_keyboard_diagnostics_do_not_block_a_safe_upgrade(self):
        with patch.object(b, 'CONFIG', runtime.ROOT/'tests'), patch.object(b.Path, 'is_file', return_value=True), \
                patch.object(b.Path, 'is_symlink', return_value=False), patch.object(b, 'check_conflicts'), \
                patch.object(b.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, '[]', '')), \
                patch('builtins.print') as output:
            b.preflight(b.DEFAULT)
            self.assertTrue(any('diagnostics unavailable' in str(call) for call in output.call_args_list))

    def test_actual_xkb_alt_shift_consumes_modifier_but_alts_toggle_preserves_chord(self):
        library = ctypes.util.find_library('xkbcommon')
        if not library: self.skipTest('Optional development probe requires libxkbcommon')
        c = ctypes
        xkb = c.CDLL(library)
        class Names(c.Structure):
            _fields_ = [(name, c.c_char_p) for name in ('rules', 'model', 'layout', 'variant', 'options')]
        declarations = {
            'xkb_context_new': (c.c_void_p, [c.c_int]),
            'xkb_keymap_new_from_names': (c.c_void_p, [c.c_void_p, c.POINTER(Names), c.c_int]),
            'xkb_state_new': (c.c_void_p, [c.c_void_p]),
            'xkb_state_update_key': (c.c_int, [c.c_void_p, c.c_uint, c.c_int]),
            'xkb_state_serialize_mods': (c.c_uint, [c.c_void_p, c.c_int]),
            'xkb_state_unref': (None, [c.c_void_p]),
            'xkb_keymap_unref': (None, [c.c_void_p]),
            'xkb_context_unref': (None, [c.c_void_p]),
        }
        for name, (result, args) in declarations.items():
            function = getattr(xkb, name); function.restype = result; function.argtypes = args
        context = xkb.xkb_context_new(0)
        self.assertTrue(context)
        try:
            for option, expected in ((b'grp:alt_shift_toggle', [72, 65]), (b'grp:alts_toggle', [73, 73])):
                names = Names(None, None, b'us,ua', b'intl', option)
                keymap = xkb.xkb_keymap_new_from_names(context, c.byref(names), 0)
                self.assertTrue(keymap)
                try:
                    for keys, mask in zip(((133, 64, 50), (133, 50, 64)), expected):
                        state = xkb.xkb_state_new(keymap)
                        self.assertTrue(state)
                        try:
                            for key in keys: xkb.xkb_state_update_key(state, key, 1)
                            self.assertEqual(xkb.xkb_state_serialize_mods(state, 8), mask)
                        finally: xkb.xkb_state_unref(state)
                finally: xkb.xkb_keymap_unref(keymap)
        finally: xkb.xkb_context_unref(context)
