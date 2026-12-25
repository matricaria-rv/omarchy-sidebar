#!/usr/bin/env python3
"""Stage user files, integrate, then publish the launcher; restore on failure."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from localization import translate
import tempfile
import time

import backend


def copy_path(source, destination):
    if source.is_symlink():
        destination.symlink_to(os.readlink(source))
    elif source.is_dir():
        shutil.copytree(source, destination, symlinks=True)
    else:
        shutil.copy2(source, destination)


def remove_path(path):
    if path.is_dir() and not path.is_symlink():
        shutil.rmtree(path)
    else:
        path.unlink(missing_ok=True)


def install(project, integrate=True, toggle_key=None, settings_key=None):
    if not integrate and (toggle_key is not None or settings_key is not None):
        raise RuntimeError('Shortcut overrides require Hyprland integration; omit --no-integrate. '
                           'Saving keys without updating their bindings would break ownership checks.')
    app = Path.home() / '.local/share/omarchy-sidebar'
    launcher = Path.home() / '.local/bin/omarchy-sidebar'
    target = app / 'scripts/omarchy-sidebar'
    state = Path(os.environ.get('XDG_STATE_HOME', str(Path.home()/'.local/state')))
    runtime = Path(os.environ.get('XDG_RUNTIME_DIR', str(state/'omarchy-sidebar'))) / 'omarchy-sidebar'
    lock_path = runtime/'process.lock'
    if lock_path.exists():
        with lock_path.open('a') as lock:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                raise RuntimeError('Sidebar is running. Run omarchy-sidebar stop before updating.')

    for path in (app, app / 'qml', app / 'scripts'):
        if path.is_symlink():
            raise RuntimeError(f'Refusing to install through symlink: {path}')
    if launcher.exists() or launcher.is_symlink():
        if not launcher.is_symlink() or os.readlink(launcher) != str(target):
            raise RuntimeError('Existing launcher is not owned by this installer; refusing to replace it.')
    config_path = backend.ROOT / 'config.json'
    config = backend.validate(json.loads(config_path.read_text(encoding='utf-8')) if config_path.exists() else backend.DEFAULT)
    for key, value in (('toggleKey', toggle_key), ('settingsKey', settings_key)):
        if value is not None:
            config['behavior'][key] = value
    config = backend.validate(config)
    if integrate:
        backend.preflight(config)

    app.parent.mkdir(parents=True, exist_ok=True)
    stage = Path(tempfile.mkdtemp(prefix='.omarchy-sidebar-install-', dir=app.parent))
    existed = app.exists()
    paths = [app / 'qml', app / 'scripts', launcher, config_path]
    if integrate:
        paths.extend([backend.CONFIG / 'hypr/hyprland.lua', backend.CONFIG / 'hypr/hyprland.conf',
                      backend.ROOT / 'hyprland.lua', backend.ROOT / 'hyprland.conf', backend.ROOT / 'installed'])
    snapshots = {}
    preserve_stage = False
    temporary_link = launcher.with_name('.omarchy-sidebar-link-' + str(os.getpid()))
    code_backups = []
    try:
        for index, path in enumerate(paths):
            saved = stage / ('old-' + str(index))
            if path.exists() or path.is_symlink():
                copy_path(path, saved)
                snapshots[path] = saved
            else:
                snapshots[path] = None
        for component in ('qml', 'scripts'):
            shutil.copytree(project / component, stage / component, symlinks=True,
                            ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
        try:
            app.mkdir(parents=True, exist_ok=True)
            for component in ('qml', 'scripts'):
                remove_path(app / component)
                os.replace(stage / component, app / component)
            if integrate:
                backend.integrate(config, persist=True)
            else:
                backend.write_config(config)
            # Only now can a first installation be launched through ~/.local/bin.
            launcher.parent.mkdir(parents=True, exist_ok=True)
            temporary_link.symlink_to(target)
            os.replace(temporary_link, launcher)
            for component in ('qml', 'scripts'):
                saved = snapshots[app / component]
                if saved is not None:
                    backup = app / (component + '.bak.' + str(time.time_ns()))
                    code_backups.append(backup)
                    copy_path(saved, backup)
        except Exception as original:
            try:
                for path, saved in reversed(list(snapshots.items())):
                    remove_path(path)
                    if saved is not None:
                        path.parent.mkdir(parents=True, exist_ok=True)
                        copy_path(saved, path)
                for path in code_backups:
                    remove_path(path)
                if not existed and app.exists():
                    app.rmdir()
                if integrate:
                    try:
                        subprocess.run(['hyprctl', 'reload'], capture_output=True, timeout=5)
                    except (OSError, subprocess.TimeoutExpired):
                        pass
            except Exception as rollback_error:
                preserve_stage = True
                raise RuntimeError(f'{original}; rollback failed: {rollback_error}. Recovery files: {stage}') from original
            raise
    finally:
        temporary_link.unlink(missing_ok=True)
        if not preserve_stage:
            shutil.rmtree(stage)
    print('Installed' + (' with Hyprland integration.' if integrate else ' without changing Hyprland integration.'))
    print('Run ~/.local/bin/omarchy-sidebar start')


def main():
    if os.geteuid() == 0:
        raise RuntimeError('Run as your desktop user, without sudo.')
    parser = argparse.ArgumentParser()
    parser.add_argument('--no-integrate', action='store_true')
    parser.add_argument('--toggle-key')
    parser.add_argument('--settings-key')
    args = parser.parse_args()
    install(Path(__file__).resolve().parents[1], not args.no_integrate, args.toggle_key, args.settings_key)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        print(translate('Installation failed; previous installation preserved.')+'\n'+translate(error), file=sys.stderr)
        sys.exit(1)
