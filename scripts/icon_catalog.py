#!/usr/bin/env python3
"""Freedesktop icon discovery in a separate, finite worker; metadata only, no images."""
import configparser
import json
import os
from pathlib import Path
import subprocess
import sys

FORMATS = {'.svg', '.png', '.xpm', '.jpg', '.jpeg'}
CONTEXTS = {'places':'folders', 'apps':'applications', 'applications':'applications',
            'devices':'devices', 'mimetypes':'documents', 'actions':'actions'}


def read_ini(path):
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    try: parser.read(path, encoding='utf-8')
    except (OSError, UnicodeError, configparser.Error): return configparser.ConfigParser()
    return parser


def roots():
    home = Path.home()
    data = [Path(os.environ.get('XDG_DATA_HOME') or str(home/'.local/share'))]
    data += [Path(p) for p in (os.environ.get('XDG_DATA_DIRS') or '/usr/local/share:/usr/share').split(':') if p]
    data = [path for path in data if path.is_absolute()]
    return list(dict.fromkeys([home/'.icons']+[p/'icons' for p in data])), [p/'pixmaps' for p in data]


def active_theme():
    config = Path(os.environ.get('XDG_CONFIG_HOME') or str(Path.home()/'.config'))
    candidates = [('qt6ct/qt6ct.conf','Appearance','icon_theme'), ('qt5ct/qt5ct.conf','Appearance','icon_theme'),
                  ('kdeglobals','Icons','Theme'), ('gtk-4.0/settings.ini','Settings','gtk-icon-theme-name'),
                  ('gtk-3.0/settings.ini','Settings','gtk-icon-theme-name')]
    platform = os.environ.get('QT_QPA_PLATFORMTHEME', '')
    if 'gtk' in platform: candidates = candidates[3:]+candidates[:3]
    for filename, section, key in candidates:
        value = read_ini(config/filename).get(section, key, fallback='').strip().strip('"')
        if value: return value
    try:
        result = subprocess.run(['gsettings','get','org.gnome.desktop.interface','icon-theme'], capture_output=True, text=True, timeout=2)
        if result.returncode == 0 and result.stdout.strip(): return result.stdout.strip().strip("'") or 'hicolor'
    except (OSError, subprocess.SubprocessError): pass
    return 'hicolor'


def theme_order(theme, icon_roots):
    result, seen = [], set()
    def visit(name):
        if name in seen or not name or '/' in name or name in ('.', '..'): return
        seen.add(name); result.append(name)
        parents = []
        for root in icon_roots:
            for parent in read_ini(root/name/'index.theme').get('Icon Theme','Inherits',fallback='').split(','):
                if parent.strip() and parent.strip() not in parents: parents.append(parent.strip())
        for parent in parents: visit(parent)
    visit(theme)
    visit('hicolor')
    # Offer other installed themes too; Qt determines whether to keep a symbolic name.
    for root in icon_roots:
        try: names = sorted(p.name for p in root.iterdir() if p.is_dir())
        except OSError: continue
        for name in names: visit(name)
    return result


def category(context, path, name):
    if name.startswith(('folder', 'user-home', 'user-trash')): return 'folders'
    value = context.lower()
    if value in CONTEXTS: return CONTEXTS[value]
    for part in reversed(path.parts):
        if part.lower() in CONTEXTS: return CONTEXTS[part.lower()]
    return 'other'


def discover(theme=None):
    icon_roots, pixmaps = roots()
    theme = theme or active_theme()
    found = {}
    def add(path, context, theme_name):
        if path.suffix.lower() not in FORMATS or not path.is_file(): return
        name = path.stem
        if name not in found:
            found[name] = dict(name=name, category=category(context,path,name), path=path.absolute().as_uri(), theme=theme_name)
    for theme_name in theme_order(theme, icon_roots):
        for root in icon_roots:
            base = root/theme_name
            parser = read_ini(base/'index.theme')
            directories = (parser.get('Icon Theme','Directories',fallback='')+','+parser.get('Icon Theme','ScaledDirectories',fallback='')).split(',')
            directories = list(dict.fromkeys(p.strip() for p in directories if p.strip()))
            if directories:
                def score(directory):
                    try: size = parser.getint(directory, 'Size', fallback=48)
                    except ValueError: size = 48
                    return (abs(size-48), directory)
                for directory in sorted(directories, key=score):
                    if Path(directory).is_absolute() or '..' in Path(directory).parts: continue
                    context = parser.get(directory,'Context',fallback='')
                    try: paths = sorted((base/directory).iterdir())
                    except OSError: continue
                    for path in paths: add(path, context, theme_name)
            else:
                # No symlink-directory traversal: cycles in malformed themes stay finite.
                for folder, dirs, files in os.walk(base, followlinks=False):
                    if len(Path(folder).relative_to(base).parts) >= 5: dirs[:] = []
                    dirs.sort()
                    for filename in sorted(files): add(Path(folder)/filename, '', theme_name)
    for root in icon_roots+pixmaps:
        try: paths = sorted(root.iterdir())
        except OSError: continue
        for path in paths: add(path, '', '')
    return theme, sorted(found.values(), key=lambda entry: entry['name'].casefold())


def main():
    theme, icons = discover(sys.argv[1] if len(sys.argv)>1 else None)
    for offset in range(0, len(icons), 256):
        print(json.dumps(dict(icons=icons[offset:offset+256], theme=theme, done=False), ensure_ascii=False), flush=True)
    print(json.dumps(dict(icons=[], theme=theme, done=True)), flush=True)


if __name__ == '__main__':
    try: main()
    except (OSError, ValueError, configparser.Error) as error:
        print(json.dumps(dict(error=str(error), done=True)), flush=True)
        sys.exit(1)
