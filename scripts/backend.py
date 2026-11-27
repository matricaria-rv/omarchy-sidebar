#!/usr/bin/env python3
"""Configuration, theme bridge and reversible user-only Hyprland integration."""
import copy
import json
import os
from pathlib import Path
import re
import shutil
import shlex
import stat
import subprocess
import sys
import tempfile
import time
import tomllib
import traceback
import threading

CONFIG = Path(os.environ.get('XDG_CONFIG_HOME', str(Path.home() / '.config')))
ROOT = CONFIG / 'omarchy-sidebar'
DEFAULT = {'version': 1, 'appearance': {'columns': 3, 'rows': 12, 'iconSize': 48,
    'spacing': 12, 'opacity': 0.95, 'radius': 16, 'autoTheme': True,
    'background': '#1a1b26', 'foreground': '#c0caf5', 'accent': '#7aa2f7', 'followBarStyle': True},
    'behavior': {'toggleKey': 'SUPER + Z', 'settingsKey': 'SUPER + SHIFT + Z',
    'edgeWidth': 2, 'edgeStart': 0, 'edgeEnd': 100, 'openDelay': 150,
    'hideDelay': 300, 'animationDuration': 180, 'autostart': True, 'blockFullscreen': True},
    'pages': [{'id': 'main', 'items': []}]}


def validate(value):
    result = copy.deepcopy(DEFAULT)
    if (not isinstance(value, dict) or type(value.get('version', 1)) is not int
            or value.get('version', 1) != 1):
        raise ValueError('Unsupported configuration version')
    for group in ('appearance', 'behavior'):
        fields = value.get(group, {})
        if not isinstance(fields, dict):
            raise ValueError(f'{group} must be an object')
        if fields.keys() - result[group].keys():
            raise ValueError(f'Unknown fields in {group}')
        result[group].update(fields)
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
        if not isinstance(result['appearance'][key], str) or not re.fullmatch(r'#[0-9a-fA-F]{6}', result['appearance'][key]):
            raise ValueError(f'Invalid color: {key}')
    b = result['behavior']
    if b['edgeStart'] >= b['edgeEnd']:
        raise ValueError('Activation zone start must precede end')
    for key in ('autoTheme', 'followBarStyle'):
        if not isinstance(result['appearance'][key], bool):
            raise ValueError(f'Invalid boolean {key}')
    for key in ('autostart', 'blockFullscreen'):
        if not isinstance(b[key], bool):
            raise ValueError(f'Invalid boolean {key}')
    for key in ('toggleKey', 'settingsKey'):
        b[key] = normalize_shortcut(b[key])
    if b['toggleKey'] == b['settingsKey']:
        raise ValueError('Shortcuts must differ')
    pages = value.get('pages', result['pages'])
    if (not isinstance(pages, list) or len(pages) != 1
            or not isinstance(pages[0], dict) or pages[0].get('id') != 'main'
            or not isinstance(pages[0].get('items'), list)):
        raise ValueError('v0.1 supports exactly one main page with an items array')
    occupied = set()
    for item in pages[0]['items']:
        if not isinstance(item, dict):
            raise ValueError('Item must be an object')
        pos = (item.get('row'), item.get('column'))
        if any(not isinstance(n, int) or isinstance(n, bool) for n in pos) or min(pos) < 0 or max(pos) > 1000 or pos in occupied:
            raise ValueError('Invalid or duplicate cell')
        occupied.add(pos)
        if item.get('kind') not in ('desktop', 'command') or not isinstance(item.get('name'), str) or not item['name'].strip():
            raise ValueError('Invalid item name or kind')
        if not isinstance(item.get('icon', ''), str):
            raise ValueError('Icon must be a string')
        key = 'desktopId' if item['kind'] == 'desktop' else 'command'
        if not isinstance(item.get(key), str) or not item[key].strip() or '\0' in item[key]:
            raise ValueError(f'Missing or invalid {key}')
    result['pages'] = copy.deepcopy(pages)
    return result


MODIFIERS = {'SUPER': 64, 'CTRL': 4, 'ALT': 8, 'SHIFT': 1}


def normalize_shortcut(value):
    if not isinstance(value, str):
        raise ValueError('Shortcut must be a string')
    parts = value.upper().split(' + ')
    if (len(parts) < 2 or any(p not in MODIFIERS for p in parts[:-1])
            or not re.fullmatch(r'[A-Z0-9]+', parts[-1])
            or len(set(parts[:-1])) != len(parts[:-1])):
        raise ValueError('Use shortcut format SUPER + SHIFT + Z, without duplicate modifiers')
    return ' + '.join([m for m in MODIFIERS if m in parts[:-1]] + [parts[-1]])


def atomic(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    previous_mode = stat.S_IMODE(path.stat().st_mode) if path.exists() else 0o600
    fd, name = tempfile.mkstemp(dir=path.parent, prefix='.' + path.name)
    os.fchmod(fd, previous_mode)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8') as stream:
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
    return validate(json.loads(path.read_text(encoding='utf-8')))


def read_toml(path):
    try:
        return tomllib.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError):
        return {}


def css_color(value, variables):
    for _ in range(8):
        if value.startswith('@'):
            value = variables.get(value[1:], '').strip()
        else:
            break
    if re.fullmatch(r'#[0-9a-fA-F]{6}', value):
        return value, 1.0
    match = re.fullmatch(r'rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([\d.]+))?\s*\)', value)
    if match:
        rgb = [int(match[i]) for i in (1, 2, 3)]
        alpha = float(match[4] or 1)
        if all(0 <= part <= 255 for part in rgb) and 0 <= alpha <= 1:
            return '#' + ''.join(f'{part:02x}' for part in rgb), alpha
    if value == 'transparent':
        return '#000000', 0.0
    return None


def read_css(path, seen=None):
    seen = set() if seen is None else seen
    path = path.resolve()
    if path in seen or len(seen) >= 8:
        return ''
    seen.add(path)
    try:
        if path.stat().st_size > 1024*1024: return ''
        content = re.sub(r'/\*.*?\*/', '', path.read_text(), flags=re.S)
    except (OSError, ValueError):
        return ''
    def include(match):
        target = match[1]
        if '://' in target: return ''
        return read_css(path.parent / target, seen)
    return re.sub(r'@import\s+["\']([^"\']+)["\']\s*;', include, content)


def theme():
    state = Path(os.environ.get('XDG_STATE_HOME', str(Path.home()/'.local/state')))
    directories = [CONFIG/'omarchy/current/theme', state/'omarchy/current/theme']
    directory = next((p for p in reversed(directories) if (p/'colors.toml').is_file()), directories[0])
    palette = read_toml(directory/'colors.toml')
    result = {k: palette[k] if isinstance(palette.get(k), str) and re.fullmatch(r'#[0-9a-fA-F]{6}', palette[k])
              else DEFAULT['appearance'][k] for k in ('background', 'foreground', 'accent')}
    # Current Omarchy bar is a flat, borderless surface. Preserve grid preferences separately.
    result.update(opacity=1.0, radius=0, borderWidth=0, borderColor=result['foreground'], source=str(directory))
    shell = read_toml(directory/'shell.toml')
    user_shell = read_toml(CONFIG/'omarchy/shell.toml')
    bar = dict(shell['bar']) if isinstance(shell.get('bar'), dict) else {}
    if isinstance(user_shell.get('bar'), dict): bar.update(user_shell['bar'])
    for key, target in (('background', 'background'), ('text', 'foreground')):
        parsed = css_color(str(bar.get(key, '')), {})
        if parsed: result[target] = parsed[0]
    alpha = bar.get('background-alpha', 1.0)
    if isinstance(alpha, (int, float)) and 0 <= alpha <= 1: result['opacity'] = alpha
    try:
        config = json.loads((CONFIG/'omarchy/shell.json').read_text())
        if config.get('bar', {}).get('transparent'): result['opacity'] = 0.0
    except (OSError, ValueError, AttributeError):
        pass
    css_path = CONFIG/'waybar/style.css'
    if css_path.is_file():
        content = read_css(css_path)
        variables = dict(re.findall(r'@define-color\s+([\w-]+)\s+([^;]+);', content))
        content = re.sub(r'@define-color\s+[\w-]+\s+[^;]+;', '', content)
        declarations = {}
        for selector, body in re.findall(r'([^{}]+)\{([^{}]*)\}', content):
            if any(part.strip() in ('*', '#waybar', 'window#waybar') for part in selector.split(',')):
                declarations.update(dict(re.findall(r'([\w-]+)\s*:\s*([^;]+);', body)))
        parsed = css_color(declarations.get('background-color', declarations.get('background', '')).strip(), variables)
        if parsed: result['background'], result['opacity'] = parsed
        parsed = css_color(declarations.get('color', '').strip(), variables)
        if parsed: result['foreground'] = parsed[0]
        for key, target in (('border-radius', 'radius'), ('border-width', 'borderWidth')):
            value = declarations.get(key, '0').strip()
            if re.fullmatch(r'\d+(?:px)?', value): result[target] = int(value.removesuffix('px'))
        border = declarations.get('border', '')
        if border == 'none': result['borderWidth'] = 0
        elif border:
            match = re.search(r'(\d+)px', border)
            if match: result['borderWidth'] = int(match[1])
            for color in re.findall(r'#[0-9a-fA-F]{6}|@[\w-]+', border):
                parsed = css_color(color, variables)
                if parsed: result['borderColor'] = parsed[0]
        parsed = css_color(declarations.get('border-color', '').strip(), variables)
        if parsed: result['borderColor'] = parsed[0]
        opacity = declarations.get('opacity', '').strip()
        try:
            if opacity and 0 <= float(opacity) <= 1: result['opacity'] *= float(opacity)
        except ValueError: pass
        result['source'] = str(css_path)
    return result


SHORTCUT_PAIRS = [
    ('SUPER + ALT + Z', 'SUPER + ALT + SHIFT + Z'),
    ('SUPER + CTRL + SHIFT + Z', 'SUPER + CTRL + ALT + SHIFT + Z'),
    ('SUPER + ALT + F12', 'SUPER + ALT + SHIFT + F12'),
]


def read_bindings():
    proc = subprocess.run(['hyprctl', '-j', 'binds'], capture_output=True, text=True, timeout=5)
    if proc.returncode:
        raise RuntimeError('Cannot inspect active Hyprland bindings. Run inside your Hyprland session: hyprctl -j binds')
    binds = json.loads(proc.stdout)
    if not isinstance(binds, list) or any(not isinstance(binding, dict) for binding in binds):
        raise ValueError('Invalid response from hyprctl -j binds')
    return binds


def owned_binding(binding):
    if binding.get('dispatcher') not in ('exec', 'execr'):
        return False
    try:
        command = shlex.split(binding.get('arg', ''))
        for _ in range(4):
            if command[:1] == ['exec']:
                command = command[1:]
            elif command and command[0] in ('uwsm-app', '/usr/bin/uwsm-app') and '--' in command:
                command = command[command.index('--')+1:]
            elif command[:3] == ['uwsm', 'app', '--']:
                command = command[3:]
            elif len(command) == 3 and command[0] in ('sh', 'bash', '/bin/sh', '/bin/bash', '/usr/bin/sh', '/usr/bin/bash') and command[1] in ('-c', '-lc'):
                command = shlex.split(command[2])
            else:
                break
    except (ValueError, TypeError):
        return False
    if len(command) != 2 or command[1] not in ('toggle', 'settings'):
        return False
    executable = command[0].replace('${HOME}/', str(Path.home())+'/').replace('$HOME/', str(Path.home())+'/')
    if executable == 'omarchy-sidebar':
        executable = shutil.which(executable) or ''
    candidates = [Path.home()/'.local/bin/omarchy-sidebar', Path.home()/'.local/share/omarchy-sidebar/scripts/omarchy-sidebar',
                  Path(__file__).resolve().parent/'omarchy-sidebar']
    return bool(executable) and any(Path(executable).expanduser().resolve() == p.resolve() for p in candidates)


def shortcut_collisions(shortcut, binds):
    parts = normalize_shortcut(shortcut).split(' + ')
    mask = sum(MODIFIERS[p] for p in parts[:-1])
    return [binding for binding in binds
            if binding.get('modmask') == mask
            and str(binding.get('key', '')).upper() == parts[-1]
            and not owned_binding(binding)]


def available_shortcuts(binds):
    return [pair for pair in SHORTCUT_PAIRS
            if all(not shortcut_collisions(shortcut, binds) for shortcut in pair)]


def check_conflicts(config, binds=None):
    """Refuse collisions; never unbind or select replacements automatically."""
    if binds is None:
        binds = read_bindings()
    conflicts = []
    for name in ('toggleKey', 'settingsKey'):
        shortcut = config['behavior'][name]
        for binding in shortcut_collisions(shortcut, binds):
            dispatcher = binding.get('dispatcher', 'unknown dispatcher')
            description = binding.get('description', '')
            conflicts.append(f'{shortcut}: {dispatcher} {binding.get("arg", "")} {description}'.strip())
    if conflicts:
        message = 'Shortcut conflict(s):\n  ' + '\n  '.join(conflicts)
        pairs = available_shortcuts(binds)
        if pairs:
            toggle, settings = pairs[0]
            message += ('\nAvailable candidate pair in current keysym bindings (no changes made):'
                        f'\n  ./install.sh --toggle-key "{toggle}" --settings-key "{settings}"')
        message += '\nUse ./install.sh --suggest-shortcuts to inspect alternatives, or --no-integrate for a trial.'
        raise RuntimeError(message)


def preflight(config):
    main = CONFIG / 'hypr' / ('hyprland.lua' if (CONFIG / 'hypr/hyprland.lua').exists() else 'hyprland.conf')
    if not main.is_file() or main.is_symlink():
        raise RuntimeError('Integration requires a regular Hyprland user configuration file; use --no-integrate for a trial')
    check_conflicts(config)


def print_shortcuts():
    binds = read_bindings()
    for shortcut in ('SUPER + Z', 'SUPER + SHIFT + Z'):
        collisions = shortcut_collisions(shortcut, binds)
        print(f'{shortcut}: ' + ('occupied' if collisions else 'available in current keysym bindings'))
        for binding in collisions:
            print(f'  {binding.get("dispatcher", "unknown dispatcher")} {binding.get("arg", "")}')
    pairs = available_shortcuts(binds)
    for toggle, settings in pairs:
        print(f'Available pair: {toggle} / {settings}')
    if not pairs:
        print('No candidate pair available. Review hyprctl -j binds and choose other shortcuts.')
    print('Keycode bindings still need manual review. No bindings or configuration changed.')


BEGIN = '# BEGIN omarchy-sidebar'
END = '# END omarchy-sidebar'


def _integrate(config, remove=False, check=True, persist=False):
    hypr = CONFIG / 'hypr'
    lua = (hypr / 'hyprland.lua').exists()
    main = hypr / ('hyprland.lua' if lua else 'hyprland.conf')
    begin, end = (BEGIN.replace('#', '--'), END.replace('#', '--')) if lua else (BEGIN, END)
    if not main.is_file():
        if remove:
            if (ROOT / 'installed').exists():
                for name in ('hyprland.lua', 'hyprland.conf', 'installed'):
                    (ROOT / name).unlink(missing_ok=True)
            return
        raise RuntimeError('No Hyprland user configuration found; use --no-integrate for a trial')
    existing = main.read_text(encoding='utf-8')
    pattern = re.compile(r'\n?' + re.escape(begin) + r'\n.*?' + re.escape(end) + r'\n?', re.S)
    if existing.count(begin) != existing.count(end) or existing.count(begin) > 1:
        raise RuntimeError('Malformed sidebar integration markers; restore the main config from backup')
    if begin in existing and not pattern.search(existing):
        raise RuntimeError('Sidebar integration markers are out of order or incomplete')
    clean = pattern.sub('\n', existing)
    generated = ROOT / ('hyprland.lua' if lua else 'hyprland.conf')
    managed = (ROOT / 'installed').exists() or begin in existing
    if remove and not managed:
        return
    if main.is_symlink():
        raise RuntimeError('Hyprland main config is a symlink; integration requires a regular file')
    if not remove and generated.exists() and not managed:
        raise RuntimeError('Existing generated-config path is not owned by this installation')
    if not lua and any(c in str(generated) + str(Path.home()) for c in '\r\n$#'):
        raise RuntimeError('Legacy Hyprland config paths cannot contain newline, $ or #')
    if not remove:
        if check:
            check_conflicts(config)
        launcher = str(Path.home() / '.local/bin/omarchy-sidebar')
        # JSON string quoting is also valid Lua string quoting for normal paths.
        if lua:
            lines = [f'o.bind({json.dumps(config["behavior"][key], ensure_ascii=False)}, "Omarchy Sidebar", {json.dumps(shlex_command(launcher, action), ensure_ascii=False)})'
                     for key, action in [('toggleKey', 'toggle'), ('settingsKey', 'settings')]]
            if config['behavior']['autostart']:
                lines.append(f'o.launch_on_start({json.dumps(shlex_command(launcher, "start"), ensure_ascii=False)})')
            source = f'dofile({json.dumps(str(generated), ensure_ascii=False)})'
        else:
            lines = []
            for key, action in [('toggleKey', 'toggle'), ('settingsKey', 'settings')]:
                parts = config['behavior'][key].split(' + ')
                lines.append(f'bind = {" ".join(parts[:-1])}, {parts[-1]}, exec, {shlex_command(launcher, action)}')
            if config['behavior']['autostart']:
                lines.append(f'exec-once = {shlex_command(launcher, "start")}')
            source = 'source = ' + str(generated)
        if generated.is_symlink():
            raise RuntimeError('Refusing to replace a symlink at the generated configuration path')
        write_changed(generated, '\n'.join(lines) + '\n')
        atomic(ROOT / 'installed', '')
        clean = clean.rstrip() + f'\n\n{begin}\n{source}\n{end}\n'
    if clean != existing:
        backup(main)
        atomic(main, clean)
    if remove:
        generated.unlink(missing_ok=True)
        (ROOT / 'installed').unlink(missing_ok=True)
    if persist:
        write_config(config)
    if check:
        reload_result = subprocess.run(['hyprctl', 'reload'], capture_output=True, text=True, timeout=5)
        errors = subprocess.run(['hyprctl', 'configerrors'], capture_output=True, text=True, timeout=5)
        if reload_result.returncode or errors.returncode or errors.stdout.strip() not in ('', 'ok'):
            raise RuntimeError('Hyprland validation failed: ' + reload_result.stderr + errors.stdout + errors.stderr)


def integrate(config, remove=False, check=True, persist=False):
    """Restore every affected file when reload or validation fails."""
    hypr = CONFIG / 'hypr'
    paths = [hypr / 'hyprland.lua', hypr / 'hyprland.conf',
             ROOT / 'hyprland.lua', ROOT / 'hyprland.conf', ROOT / 'installed', ROOT / 'config.json']
    snapshots = {p: p.read_bytes() if p.exists() else None for p in paths}
    modes = {p: stat.S_IMODE(p.stat().st_mode) for p in paths if p.exists()}
    try:
        _integrate(config, remove, check, persist)
    except Exception:
        changed = [p for p in paths if (p.read_bytes() if p.exists() else None) != snapshots[p]]
        for path in changed:
            content = snapshots[path]
            if content is None:
                path.unlink(missing_ok=True)
            else:
                atomic(path, content.decode('utf-8'))
                path.chmod(modes[path])
        if check and changed:
            try:
                subprocess.run(['hyprctl', 'reload'], capture_output=True, timeout=5)
            except (OSError, subprocess.TimeoutExpired):
                pass
        raise


def shlex_command(path, action):
    return shlex.quote(path) + ' ' + action


def application_command(command):
    # A new POSIX session does not escape a systemd cgroup. Launch GUI apps outside
    # the Sidebar service so KillMode=control-group never terminates them on stop.
    if os.environ.get('OMARCHY_SIDEBAR_SERVICE') != '1':
        return command
    if shutil.which('uwsm-app'):
        return ['uwsm-app', '--'] + command
    wrapper = ['systemd-run', '--user', '--quiet', '--collect', '--service-type=exec']
    for key in ('PATH', 'WAYLAND_DISPLAY', 'DISPLAY', 'HYPRLAND_INSTANCE_SIGNATURE',
                'XDG_RUNTIME_DIR', 'XDG_CONFIG_HOME', 'XDG_DATA_HOME', 'XDG_DATA_DIRS',
                'DBUS_SESSION_BUS_ADDRESS'):
        if key in os.environ: wrapper.append('--setenv='+key+'='+os.environ[key])
    return wrapper + ['--'] + command


def launch_command(command):
    if not isinstance(command, str) or not command.strip() or '\0' in command:
        raise ValueError('Invalid custom command')
    raw = ['/bin/sh', '-c', command]
    wrapped = application_command(raw)
    if wrapped != raw:
        result = subprocess.run(wrapped, capture_output=True, text=True, timeout=10, start_new_session=True)
        if result.returncode: raise RuntimeError(result.stderr.strip() or 'Application scope launch failed')
    else:
        child = subprocess.Popen(raw, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                 stderr=subprocess.DEVNULL, start_new_session=True)
        threading.Thread(target=child.wait, daemon=True).start()


def launch_desktop(desktop_id):
    """Use GIO for Desktop Entry field codes, Terminal and D-Bus activation."""
    roots = [Path(os.environ.get('XDG_DATA_HOME', str(Path.home() / '.local/share')))]
    roots.extend(Path(p) for p in os.environ.get('XDG_DATA_DIRS', '/usr/local/share:/usr/share').split(':') if p)
    for root in roots:
        applications = root / 'applications'
        for path in sorted(applications.rglob('*.desktop')):
            identifier = str(path.relative_to(applications)).replace('/', '-')
            if identifier == desktop_id or identifier.removesuffix('.desktop') == desktop_id:
                result = subprocess.run(application_command(['gio', 'launch', str(path)]), capture_output=True, text=True, timeout=10, start_new_session=True)
                if result.returncode:
                    raise RuntimeError(result.stderr.strip() or 'Application launch failed')
                return
    raise ValueError('Desktop entry no longer exists: ' + desktop_id)


def write_changed(path, content):
    if path.exists() and path.read_text(encoding='utf-8') == content:
        return
    backup(path)
    atomic(path, content)


def write_config(config):
    write_changed(ROOT / 'config.json', json.dumps(config, ensure_ascii=False, indent=2) + '\n')


def handle(request):
    if not isinstance(request, dict) or request.get('action') not in ('load', 'save', 'launch'):
        raise ValueError('Unknown backend action')
    if request['action'] == 'launch':
        item = request['config']
        if item.get('kind', 'desktop') == 'command': launch_command(item['command'])
        else: launch_desktop(item['desktopId'])
    if request['action'] == 'save':
        config = validate(request['config'])
        previous = load()
        keys = ('toggleKey', 'settingsKey', 'autostart')
        changed = any(config['behavior'][key] != previous['behavior'][key] for key in keys)
        if (ROOT / 'installed').exists() and changed:
            integrate(config, persist=True)
        else:
            write_config(config)
    return {'config': load(), 'theme': theme(), 'action': request['action']}


def doctor():
    """Read-only diagnostics for the first run; never create config or reload Hyprland."""
    checks = {}
    for binary in ('qs', 'python3', 'gio', 'hyprctl'):
        checks[binary] = 'ok' if shutil.which(binary) else 'missing'
    path = ROOT / 'config.json'
    try:
        config = validate(json.loads(path.read_text(encoding='utf-8'))) if path.exists() else copy.deepcopy(DEFAULT)
        checks['config'] = 'ok' if path.exists() else 'not created yet (defaults valid)'
    except (OSError, ValueError, TypeError) as error:
        config = None
        checks['config'] = str(error)
    main = CONFIG / 'hypr' / ('hyprland.lua' if (CONFIG / 'hypr/hyprland.lua').exists() else 'hyprland.conf')
    checks['hyprlandConfig'] = 'ok' if main.is_file() and not main.is_symlink() else 'missing or symlink (integration unavailable)'
    try:
        if config is None:
            raise ValueError('Fix config before checking shortcuts')
        check_conflicts(config)
        result = subprocess.run(['hyprctl', 'configerrors'], capture_output=True, text=True, timeout=5)
        if result.returncode or result.stdout.strip() not in ('', 'ok'):
            raise RuntimeError(result.stdout.strip() or result.stderr.strip() or 'hyprctl failed')
        checks['hyprland'] = 'ok (IPC accessible, no shortcut conflicts or config errors)'
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        checks['hyprland'] = str(error)
    print(json.dumps(checks, ensure_ascii=False, indent=2))


def main():
    if len(sys.argv) > 1:
        if sys.argv[1] == 'doctor':
            doctor()
        elif sys.argv[1] == 'shortcuts':
            print_shortcuts()
        elif sys.argv[1] == 'init':
            load()
        elif sys.argv[1] == 'preflight':
            preflight(load())
        elif sys.argv[1] == 'integrate':
            integrate(load())
        elif sys.argv[1] == 'remove':
            integrate(DEFAULT, remove=True, check=not ('--offline' in sys.argv))
        else:
            raise ValueError('Unknown backend command')
        return
    print(f'backend ready pid={os.getpid()}', file=sys.stderr, flush=True)
    for line in sys.stdin:
        request = None
        try:
            request = json.loads(line)
            result = handle(request)
        except Exception as error:
            action = request.get('action') if isinstance(request, dict) else '<invalid>'
            print(f'backend request action={action}: {type(error).__name__}: {error}', file=sys.stderr, flush=True)
            if not isinstance(error, (OSError, ValueError, RuntimeError, subprocess.SubprocessError)):
                traceback.print_exc(file=sys.stderr)
            result = {'error': str(error), 'action': action}
        print(json.dumps(result, ensure_ascii=False), flush=True)
    print('backend stdin closed; exiting normally', file=sys.stderr, flush=True)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        print(f'omarchy-sidebar: {error}', file=sys.stderr)
        sys.exit(1)
