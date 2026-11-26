#!/usr/bin/env python3
"""Configuration, theme bridge and reversible user-only Hyprland integration."""
import copy
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import tomllib

CONFIG = Path(os.environ.get('XDG_CONFIG_HOME', str(Path.home() / '.config')))
ROOT = CONFIG / 'omarchy-sidebar'
DEFAULT = {'version': 1, 'appearance': {'columns': 3, 'rows': 12, 'iconSize': 48,
    'spacing': 12, 'opacity': 0.95, 'radius': 16, 'autoTheme': True,
    'background': '#1a1b26', 'foreground': '#c0caf5', 'accent': '#7aa2f7'},
    'behavior': {'toggleKey': 'SUPER + Z', 'settingsKey': 'SUPER + SHIFT + Z',
    'edgeWidth': 2, 'edgeStart': 0, 'edgeEnd': 100, 'openDelay': 150,
    'hideDelay': 300, 'animationDuration': 180, 'autostart': True, 'blockFullscreen': True},
    'pages': [{'id': 'main', 'items': []}]}


def validate(value):
    result = copy.deepcopy(DEFAULT)
    if not isinstance(value, dict) or value.get('version', 1) != 1:
        raise ValueError('Unsupported configuration version')
    for group in ('appearance', 'behavior'):
        result[group].update(value.get(group, {}))
    ranges = {'columns': (1, 12), 'rows': (1, 40), 'iconSize': (16, 128),
              'spacing': (0, 48), 'opacity': (0.1, 1), 'radius': (0, 64),
              'edgeWidth': (1, 24), 'edgeStart': (0, 99), 'edgeEnd': (1, 100),
              'openDelay': (0, 3000), 'hideDelay': (0, 3000), 'animationDuration': (0, 2000)}
    for group in ('appearance', 'behavior'):
        for key, val in result[group].items():
            if key in ranges:
                low, high = ranges[key]
                if isinstance(val, bool) or not isinstance(val, (int, float)) or not low <= val <= high:
                    raise ValueError(f'Invalid {key}: {val}')
                if key != 'opacity' and not isinstance(val, int):
                    raise ValueError(f'{key} must be integer')
    for key in ('background', 'foreground', 'accent'):
        if not re.fullmatch(r'#[0-9a-fA-F]{6}', result['appearance'][key]):
            raise ValueError(f'Invalid color: {key}')
    b = result['behavior']
    if b['edgeStart'] >= b['edgeEnd']:
        raise ValueError('Activation zone start must precede end')
    for key in ('autoTheme',):
        if not isinstance(result['appearance'][key], bool):
            raise ValueError(f'Invalid boolean {key}')
    for key in ('autostart', 'blockFullscreen'):
        if not isinstance(b[key], bool):
            raise ValueError(f'Invalid boolean {key}')
    for key in ('toggleKey', 'settingsKey'):
        if not re.fullmatch(r'(?:SUPER|CTRL|ALT|SHIFT)(?: \+ (?:SUPER|CTRL|ALT|SHIFT))* \+ [A-Za-z0-9]+', b[key]):
            raise ValueError('Use shortcut format SUPER + SHIFT + Z')
    if b['toggleKey'] == b['settingsKey']:
        raise ValueError('Shortcuts must differ')
    pages = value.get('pages', result['pages'])
    if not isinstance(pages, list) or len(pages) != 1 or pages[0].get('id') != 'main':
        raise ValueError('v0.1 supports exactly one main page')
    occupied = set()
    for item in pages[0]['items']:
        pos = (item.get('row'), item.get('column'))
        if any(not isinstance(n, int) or isinstance(n, bool) for n in pos) or min(pos) < 0 or max(pos) > 1000 or pos in occupied:
            raise ValueError('Invalid or duplicate cell')
        occupied.add(pos)
        if item.get('kind') not in ('desktop', 'command') or not isinstance(item.get('name'), str):
            raise ValueError('Invalid item')
        key = 'desktopId' if item['kind'] == 'desktop' else 'command'
        if not isinstance(item.get(key), str) or not item[key].strip():
            raise ValueError(f'Missing {key}')
    result['pages'] = copy.deepcopy(pages)
    return result


def atomic(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, name = tempfile.mkstemp(dir=path.parent, prefix='.' + path.name)
    try:
        with os.fdopen(fd, 'w') as stream:
            stream.write(content)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)


def backup(path):
    if path.exists():
        shutil.copy2(path, path.with_name(path.name + '.bak.' + str(time.time_ns())))


def load():
    path = ROOT / 'config.json'
    if not path.exists():
        atomic(path, json.dumps(DEFAULT, indent=2) + '\n')
    return validate(json.loads(path.read_text()))


def theme():
    colors = {}
    try:
        colors = tomllib.loads((CONFIG / 'omarchy/current/theme/colors.toml').read_text())
    except (OSError, ValueError):
        pass
    return {k: colors.get(k, DEFAULT['appearance'][k]) for k in ('background', 'foreground', 'accent')}


def check_conflicts(config):
    """Refuse collisions; never silently unbind another application."""
    proc = subprocess.run(['hyprctl', '-j', 'binds'], capture_output=True, text=True)
    if proc.returncode:
        raise RuntimeError('Cannot inspect Hyprland bindings; run integration inside an accessible Hyprland session')
    binds = json.loads(proc.stdout)
    for name in ('toggleKey', 'settingsKey'):
        parts = config['behavior'][name].upper().split(' + ')
        mask = sum({'SHIFT': 1, 'CTRL': 4, 'ALT': 8, 'SUPER': 64}[p] for p in set(parts[:-1]))
        for binding in binds:
            if binding.get('modmask') == mask and str(binding.get('key', '')).upper() == parts[-1]:
                if 'omarchy-sidebar' not in binding.get('arg', ''):
                    raise RuntimeError(f'Shortcut conflict: {config["behavior"][name]}: {binding.get("arg", "")}')


BEGIN = '# BEGIN omarchy-sidebar'
END = '# END omarchy-sidebar'


def _integrate(config, remove=False, check=True):
    hypr = CONFIG / 'hypr'
    lua = (hypr / 'hyprland.lua').exists()
    main = hypr / ('hyprland.lua' if lua else 'hyprland.conf')
    begin, end = (BEGIN.replace('#', '--'), END.replace('#', '--')) if lua else (BEGIN, END)
    existing = main.read_text() if main.exists() else ''
    pattern = re.compile(r'\n?' + re.escape(begin) + r'\n.*?' + re.escape(end) + r'\n?', re.S)
    clean = pattern.sub('\n', existing)
    generated = ROOT / ('hyprland.lua' if lua else 'hyprland.conf')
    if not remove:
        if check:
            check_conflicts(config)
        launcher = str(Path.home() / '.local/bin/omarchy-sidebar')
        # JSON string quoting is also valid Lua string quoting for normal paths.
        if lua:
            lines = [f'o.bind({json.dumps(config["behavior"][key])}, "Omarchy Sidebar", {json.dumps(shlex_command(launcher, action))})'
                     for key, action in [('toggleKey', 'toggle'), ('settingsKey', 'settings')]]
            if config['behavior']['autostart']:
                lines.append(f'o.launch_on_start({json.dumps(shlex_command(launcher, "start"))})')
            source = f'dofile({json.dumps(str(generated))})'
        else:
            lines = []
            for key, action in [('toggleKey', 'toggle'), ('settingsKey', 'settings')]:
                parts = config['behavior'][key].split(' + ')
                lines.append(f'bind = {" ".join(parts[:-1])}, {parts[-1]}, exec, {shlex_command(launcher, action)}')
            if config['behavior']['autostart']:
                lines.append(f'exec-once = {shlex_command(launcher, "start")}')
            source = 'source = ' + str(generated)
        backup(generated)
        atomic(generated, '\n'.join(lines) + '\n')
        clean = clean.rstrip() + f'\n\n{begin}\n{source}\n{end}\n'
    if clean != existing:
        backup(main)
        atomic(main, clean)
    if remove:
        generated.unlink(missing_ok=True)
    if check:
        reload_result = subprocess.run(['hyprctl', 'reload'], capture_output=True, text=True)
        errors = subprocess.run(['hyprctl', 'configerrors'], capture_output=True, text=True)
        if reload_result.returncode or errors.returncode or errors.stdout.strip() not in ('', 'ok'):
            raise RuntimeError('Hyprland validation failed: ' + reload_result.stderr + errors.stdout + errors.stderr)


def integrate(config, remove=False, check=True):
    """Restore every affected file when reload or validation fails."""
    hypr = CONFIG / 'hypr'
    paths = [hypr / 'hyprland.lua', hypr / 'hyprland.conf',
             ROOT / 'hyprland.lua', ROOT / 'hyprland.conf']
    snapshots = {p: p.read_bytes() if p.exists() else None for p in paths}
    try:
        _integrate(config, remove, check)
    except Exception:
        for path, content in snapshots.items():
            if content is None:
                path.unlink(missing_ok=True)
            else:
                atomic(path, content.decode())
        if check:
            subprocess.run(['hyprctl', 'reload'], capture_output=True)
        raise


def shlex_command(path, action):
    import shlex
    return shlex.quote(path) + ' ' + action


def launch_desktop(desktop_id):
    """Use GIO for Desktop Entry field codes, Terminal and D-Bus activation."""
    roots = [Path(os.environ.get('XDG_DATA_HOME', str(Path.home() / '.local/share')))]
    roots.extend(Path(p) for p in os.environ.get('XDG_DATA_DIRS', '/usr/local/share:/usr/share').split(':') if p)
    for root in roots:
        applications = root / 'applications'
        for path in sorted(applications.rglob('*.desktop')):
            identifier = str(path.relative_to(applications)).replace('/', '-')
            if identifier == desktop_id or identifier.removesuffix('.desktop') == desktop_id:
                result = subprocess.run(['gio', 'launch', str(path)], capture_output=True, text=True, timeout=10)
                if result.returncode:
                    raise RuntimeError(result.stderr.strip() or 'Application launch failed')
                return
    raise ValueError('Desktop entry no longer exists: ' + desktop_id)


def handle(request):
    if request['action'] == 'launch':
        launch_desktop(request['config']['desktopId'])
    if request['action'] == 'save':
        config = validate(request['config'])
        if (ROOT / 'installed').exists():
            integrate(config)
        backup(ROOT / 'config.json')
        atomic(ROOT / 'config.json', json.dumps(config, ensure_ascii=False, indent=2) + '\n')
    return {'config': load(), 'theme': theme(), 'action': request['action']}


def main():
    if len(sys.argv) > 1:
        if sys.argv[1] == 'init':
            load()
        elif sys.argv[1] == 'integrate':
            integrate(load())
        elif sys.argv[1] == 'remove':
            integrate(DEFAULT, remove=True, check=not ('--offline' in sys.argv))
        return
    for line in sys.stdin:
        try:
            result = handle(json.loads(line))
        except Exception as error:
            result = {'error': str(error)}
        print(json.dumps(result, ensure_ascii=False), flush=True)


if __name__ == '__main__':
    main()
