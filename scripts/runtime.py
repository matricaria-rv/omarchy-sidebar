#!/usr/bin/env python3
"""Detached lifetime, a single user instance, persistent logs, and targeted IPC."""
import argparse
import fcntl
import json
import logging
from logging.handlers import RotatingFileHandler
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
from localization import translate
import threading
import time

VERSION = '1.0.0'
ROOT = Path(__file__).resolve().parents[1]
STATE = Path(os.environ.get('XDG_STATE_HOME', str(Path.home()/'.local/state'))) / 'omarchy-sidebar'
RUNTIME = Path(os.environ.get('XDG_RUNTIME_DIR', str(STATE))) / 'omarchy-sidebar'
UNIT = 'omarchy-sidebar.service'
SETTINGS_TITLE = 'Omarchy Sidebar — Налаштування'
SESSION_ENV = ('WAYLAND_DISPLAY', 'DISPLAY', 'HYPRLAND_INSTANCE_SIGNATURE', 'XDG_RUNTIME_DIR',
               'XDG_CONFIG_HOME', 'XDG_DATA_HOME', 'XDG_DATA_DIRS', 'XDG_STATE_HOME',
               'XDG_CURRENT_DESKTOP', 'DBUS_SESSION_BUS_ADDRESS', 'PATH', 'QT_QPA_PLATFORM',
               'XAUTHORITY', 'QT_QPA_PLATFORMTHEME', 'QT_QUICK_CONTROLS_STYLE')


def logger():
    STATE.mkdir(parents=True, exist_ok=True, mode=0o700)
    log = logging.getLogger('omarchy-sidebar')
    if not log.handlers:
        handler = RotatingFileHandler(STATE/'runtime.log', maxBytes=2*1024*1024, backupCount=3, encoding='utf-8')
        os.chmod(STATE/'runtime.log', 0o600)
        handler.setFormatter(logging.Formatter('%(asctime)s %(levelname)s %(message)s'))
        log.addHandler(handler)
        log.setLevel(logging.INFO)
    return log


def write_metadata(path, entry):
    temporary = path.with_name('.instance-' + str(os.getpid()))
    temporary.write_text(json.dumps(entry)); temporary.chmod(0o600)
    os.replace(temporary, path)


def metadata():
    try:
        return json.loads((RUNTIME/'instance.json').read_text())
    except (OSError, ValueError):
        return {}


def lock_held():
    RUNTIME.mkdir(parents=True, exist_ok=True, mode=0o700)
    with (RUNTIME/'process.lock').open('a') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return True
    return False


def active_root():
    entry = metadata()
    if lock_held() and isinstance(entry.get('root'), str):
        return Path(entry['root'])
    return ROOT


def supervise():
    RUNTIME.mkdir(parents=True, exist_ok=True, mode=0o700)
    with (RUNTIME/'process.lock').open('a') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            logger().info('start ignored: supervisor already holds the user lock')
            return 0
        log = logger()
        entry = dict(pid=os.getpid(), root=str(ROOT), started=time.time(), version=VERSION, service=os.environ.get('OMARCHY_SIDEBAR_SERVICE') == '1')
        info = RUNTIME/'instance.json'
        write_metadata(info, entry)
        stopped = threading.Event()
        child = None
        def stop(signum, _frame):
            log.info('supervisor received signal=%s; requested shutdown', signum)
            stopped.set()
        previous = {sig: signal.signal(sig, stop) for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)}
        try:
            # Let this supervisor report a crash once; disable Quickshell's own relaunch loop.
            environment = dict(os.environ, QS_DISABLE_CRASH_HANDLER='1', NO_COLOR='1', PYTHONUNBUFFERED='1')
            log.info('launch version=%s root=%s supervisor_pid=%s', VERSION, ROOT, os.getpid())
            child = subprocess.Popen(['qs', '-n', '-p', str(ROOT/'qml')], env=environment,
                                     stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                     text=True, encoding='utf-8', errors='replace', start_new_session=True)
            entry['quickshellPid'] = child.pid
            write_metadata(info, entry)
            def capture():
                for line in child.stdout:
                    log.info('quickshell: %s', line.rstrip())
            reader = threading.Thread(target=capture, daemon=True); reader.start()
            while child.poll() is None:
                if stopped.wait(0.1):
                    try: os.killpg(child.pid, signal.SIGTERM)
                    except ProcessLookupError: pass
                    try: child.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        log.error('shutdown timeout; killing Quickshell process group')
                        os.killpg(child.pid, signal.SIGKILL); child.wait()
                    break
            code = child.wait()
            entry['returncode'] = code
            entry['requested'] = stopped.is_set()
            # Dispose of an orphan backend even if Quickshell crashed before cleaning it up.
            try: os.killpg(child.pid, signal.SIGTERM)
            except ProcessLookupError: pass
            # Detached application launches use their own sessions; kill only leftover shell/backend children.
            try: os.killpg(child.pid, signal.SIGKILL)
            except ProcessLookupError: pass
            reader.join(timeout=2)
            log.log(logging.INFO if stopped.is_set() or code == 0 else logging.ERROR,
                    'quickshell exited returncode=%s requested=%s (negative returncode is a signal); no automatic shell restart', code, stopped.is_set())
            return 0 if stopped.is_set() else code if code >= 0 else 128-code
        except Exception:
            log.exception('supervisor failure')
            if child and child.poll() is None:
                try: os.killpg(child.pid, signal.SIGKILL)
                except ProcessLookupError: pass
                child.wait()
            return 1
        finally:
            entry['finished'] = time.time()
            write_metadata(info, entry)
            for sig, handler in previous.items(): signal.signal(sig, handler)


def systemd_available():
    if not shutil.which('systemd-run') or not shutil.which('systemctl'):
        return False
    result = subprocess.run(['systemctl', '--user', 'show-environment'], capture_output=True, timeout=5)
    return result.returncode == 0


def schedule_restart():
    """Escape the active service before stopping it; use its existing restart lock."""
    if systemd_available():
        command=['systemd-run','--user','--quiet','--collect','--on-active=1s',
                 '--timer-property=AccuracySec=100ms','--unit=omarchy-sidebar-restart-'+str(os.getpid())+'-'+str(time.time_ns())]
        for key in SESSION_ENV:
            if key in os.environ: command.append('--setenv='+key+'='+os.environ[key])
        command+=['--',sys.executable,str(ROOT/'scripts/runtime.py'),'restart']
        result=subprocess.run(command,capture_output=True,text=True,timeout=5)
        if result.returncode: raise RuntimeError('Cannot schedule restart using user service')
    else:
        if os.environ.get('OMARCHY_SIDEBAR_SERVICE')=='1': raise RuntimeError('User bus unavailable; restart from terminal')
        import launching
        source='import runpy,sys,time; time.sleep(1); sys.argv=sys.argv[1:]; runpy.run_path(sys.argv[0],run_name="__main__")'
        launching.spawn([sys.executable,'-c',source,str(ROOT/'scripts/runtime.py'),'restart'],'Restart',str(ROOT))
    logger().info('restart scheduled by explicit settings confirmation')


def start(detached=False):
    log = logger()
    if lock_held():
        print('Already running: ' + str(active_root()))
        return 0
    if not detached and systemd_available():
        subprocess.run(['systemctl', '--user', 'reset-failed', UNIT], capture_output=True, timeout=5)
        command = ['systemd-run', '--user', '--quiet', '--collect', '--unit='+UNIT, '--service-type=exec',
                   '--property=Restart=no', '--property=PartOf=graphical-session.target',
                   '--property=After=graphical-session.target', '--property=KillMode=control-group',
                   '--property=TimeoutStopSec=8', '--setenv=OMARCHY_SIDEBAR_SERVICE=1']
        for key in SESSION_ENV:
            if key in os.environ: command += ['--setenv='+key+'='+os.environ[key]]
        command += ['--', sys.executable, str(ROOT/'scripts/runtime.py'), 'supervise']
        result = subprocess.run(command, capture_output=True, text=True, timeout=10)
        if result.returncode:
            # A competing start may have created the same unit; never spawn a second fallback.
            if not lock_held():
                raise RuntimeError('Cannot start user service: ' + result.stderr.strip())
        log.info('background launch requested using systemd user unit %s', UNIT)
    else:
        log.warning('user service unavailable or explicit --detached: using setsid fallback; terminal scope cleanup may require systemd mode')
        environment = dict(os.environ)
        environment.pop('OMARCHY_SIDEBAR_SERVICE', None)
        with (STATE/'launcher.log').open('a') as output:
            subprocess.Popen([sys.executable, str(ROOT/'scripts/runtime.py'), 'supervise'],
                             stdin=subprocess.DEVNULL, stdout=output, stderr=output, env=environment,
                             start_new_session=True, close_fds=True)
    deadline = time.monotonic()+5
    while time.monotonic() < deadline:
        if lock_held() and metadata().get('quickshellPid') and not metadata().get('finished'):
            print('Started in background. Log: '+str(STATE/'runtime.log'))
            return 0
        time.sleep(0.05)
    raise RuntimeError('Supervisor did not remain running. Read: '+str(STATE/'runtime.log'))


def stop():
    if lock_held():
        entry = metadata()
        pid = entry.get('pid')
        try:
            command = Path(f'/proc/{pid}/cmdline').read_bytes().split(b'\0')
        except OSError:
            command = []
        if not isinstance(pid, int) or not any(action in command for action in (b'supervise', b'foreground')) or not any(p.endswith(b'/scripts/runtime.py') for p in command):
            raise RuntimeError('Cannot verify supervisor identity; refusing to signal an unrelated process')
        if entry.get('service') and systemd_available():
            subprocess.run(['systemctl', '--user', 'stop', UNIT], check=True, timeout=10)
        else:
            os.kill(pid, signal.SIGTERM)
        deadline = time.monotonic()+8
        while lock_held() and time.monotonic() < deadline: time.sleep(0.05)
        if lock_held(): raise RuntimeError('Supervisor did not stop within 8 seconds; inspect logs')
        print('Stopped')
        return 0
    # Upgrade compatibility: only stop an old foreground instance at this exact QML path.
    result = subprocess.run(['qs', 'kill', '-p', str(ROOT/'qml')], capture_output=True, text=True, timeout=5)
    if result.returncode:
        print('No managed instance. Legacy stop: '+(result.stderr or result.stdout).strip())
    return 0


def hypr_json(command):
    result = subprocess.run(['hyprctl', '-j', command], capture_output=True, text=True, timeout=2)
    if result.returncode:
        raise RuntimeError('hyprctl '+command+': '+(result.stderr or result.stdout).strip())
    return json.loads(result.stdout)


def focus_settings(request_id, using_lua=False):
    """Focus only this shell's settings client; focuswindow also visits its workspace."""
    log = logger()
    pid = metadata().get('quickshellPid')
    if type(pid) is not int or not lock_held():
        raise RuntimeError('Cannot verify the running shell PID for settings activation')
    # Mapping a new Qt window is asynchronous. Retry discovery finitely, never replay IPC.
    for attempt in range(10):
        clients = hypr_json('clients')
        if not isinstance(clients, list): raise ValueError('Invalid Hyprland clients response')
        matches = [client for client in clients if isinstance(client, dict)
                   and client.get('pid') == pid and client.get('title') in (SETTINGS_TITLE, 'Omarchy Sidebar — Settings')
                   and client.get('mapped', True)]
        if len(matches) > 1: raise RuntimeError('Multiple settings clients; refusing ambiguous activation')
        if matches:
            address = matches[0].get('address', '')
            if not isinstance(address, str) or not re.fullmatch(r'0x[0-9a-fA-F]+', address):
                raise ValueError('Invalid settings window address')
            log.info('settings activation request=%s address=%s workspace=%s', request_id, address,
                     matches[0].get('workspace'))
            command=['hyprctl','dispatch',f'hl.dsp.focus({{ window = "address:{address}" }})'] if using_lua else ['hyprctl','dispatch','focuswindow','address:'+address]
            result = subprocess.run(command,
                                    capture_output=True, text=True, timeout=2)
            if result.returncode or result.stdout.strip() != 'ok':
                raise RuntimeError('Settings focus dispatch failed: '+(result.stderr or result.stdout).strip())
            for _ in range(5):
                active = hypr_json('activewindow')
                if not isinstance(active, dict): raise ValueError('Invalid Hyprland activewindow response')
                if active.get('address') == address:
                    log.info('settings activated request=%s address=%s', request_id, address)
                    return
                time.sleep(0.1)
            raise RuntimeError('Settings focus was not confirmed by Hyprland')
        if attempt < 9: time.sleep(0.1)
    raise RuntimeError('Settings window did not map within the discovery budget; inspect QML logs')


def send_ipc(action):
    log = logger()
    request_id = f'{os.getpid()}-{time.time_ns()}'
    root = active_root()
    log.info('ipc request=%s action=%s root=%s', request_id, action, root)
    try:
        result = subprocess.run(['qs', 'ipc', '-p', str(root/'qml'), 'call', 'sidebar', action],
                                capture_output=True, text=True, timeout=5)
        if result.stdout: print(result.stdout, end='')
        if result.stderr: print(result.stderr, end='', file=sys.stderr)
        log.info('ipc result request=%s action=%s returncode=%s stdout=%s stderr=%s',
                 request_id, action, result.returncode, result.stdout.strip()[:1024], result.stderr.strip()[:1024])
        if result.returncode: return result.returncode
        if action == 'settings':
            response = json.loads(result.stdout)
            if not isinstance(response, dict): raise ValueError('Invalid settings IPC response')
            if not response.get('visible'):
                raise RuntimeError('Settings request rejected: '+str(response.get('reason', 'unknown')))
            focus_settings(request_id,using_lua=response.get("usingLua") is True)
        return 0
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError):
        log.exception('ipc failed request=%s action=%s', request_id, action)
        raise


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=('start', 'supervise', 'foreground', 'stop', 'restart',
                                          'toggle', 'settings', 'hide', 'status', 'logs', 'doctor', 'version'))
    parser.add_argument('--detached', action='store_true', help='explicit setsid fallback instead of systemd')
    parser.add_argument('--follow', action='store_true')
    args = parser.parse_args()
    if args.action == 'version': print(VERSION); return 0
    if args.action == 'foreground':
        logger().addHandler(logging.StreamHandler())
        return supervise()
    if args.action == 'supervise': return supervise()
    if args.action == 'start': return start(args.detached)
    if args.action == 'stop': return stop()
    if args.action == 'restart': stop(); return start(args.detached)
    if args.action == 'logs':
        path = STATE/'runtime.log'
        if not path.exists(): print('No log yet: '+str(path)); return 0
        return subprocess.call(['tail', '-n', '120']+(['-F'] if args.follow else [])+[str(path)])
    if args.action == 'doctor':
        print(json.dumps(dict(version=VERSION, supervisorActive=(RUNTIME/'process.lock').exists() and lock_held(), instance=metadata(), log=str(STATE/'runtime.log')), indent=2), flush=True)
        return subprocess.call([sys.executable, str(ROOT/'scripts/backend.py'), 'doctor'])
    return send_ipc(args.action)


if __name__ == '__main__':
    try: sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(130)
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        logger().error('command failed: %s', error)
        print('omarchy-sidebar: '+translate(error), file=sys.stderr); sys.exit(1)
