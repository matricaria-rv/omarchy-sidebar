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
import hashlib
import uuid
import math
from urllib.parse import urlsplit, unquote
import xml.etree.ElementTree as ET
import launching
import backup_archive
import diagnostics
import decorations
from types import SimpleNamespace

CONFIG = Path(os.environ.get('XDG_CONFIG_HOME', str(Path.home() / '.config')))
ROOT = CONFIG / 'omarchy-sidebar'
DEFAULT = {'version': 1, 'appearance': {'columns': 3, 'rows': 12, 'iconSize': 48,
    'spacing': 12, 'opacity': 0.95, 'radius': 16, 'autoTheme': True,
    'background': '#1a1b26', 'foreground': '#c0caf5', 'accent': '#7aa2f7', 'followBarStyle': True,
    'cellSize':0,'circularOuterDiameter':0,'circularInnerDiameter':-1,'circularRadialPosition':50,'circularAngularOffset':0,'modeStyles':{},'circularRows':1,'arcBoundarySeparators':False,'heroOffsetX':0,'heroOffsetY':0,'decorations':{},'circularBackgroundShape':'disc','carouselRotateIcons':False,'displayMode':'grid','carouselUnit':'icon','carouselLoop':False,'carouselRadius':180,'carouselIconSize':48,'carouselSpacing':16,'carouselDuration':180,'carouselBackground':True,'circularPosition':'center',
    'blockSpacing':48,'showRunning':True,'runningAutoColor':True,'runningLength':30,'runningThickness':3,'runningOpacity':1.0,'runningColor':'',
    'side':'right','lengthMode':'full','lengthPercent':70,'alignment':'center','borderWidth':1,'borderVisible':True,'borderColor':'',
    'autoSeparators':True,'autoSeparatorLength':70,'autoSeparatorThickness':1,'autoSeparatorOpacity':0.4,'autoSeparatorColor':''},
    'behavior': {'toggleKey': 'SUPER + ALT + Z', 'settingsKey': 'SUPER + ALT + F10',
    'edgeWidth': 2, 'edgeStart': 0, 'edgeEnd': 100, 'openDelay': 150,
    'hideDelay': 300, 'animationDuration': 180, 'autostart': True, 'blockFullscreen': True,
    'activationFollowsPanel':True,'errorMode':'indicator','launchMode':'focus-shift','rememberPage':True,'startPageId':'main'},
    'stylePresets':[],
    'pages': [{'id': 'main', 'name':'Головна', 'items': []}]}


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
              'openDelay': (0, 3000), 'hideDelay': (0, 3000), 'animationDuration': (0, 2000),
              'borderWidth':(0,8),'lengthPercent':(1,100),'autoSeparatorLength':(1,100),
              'autoSeparatorThickness':(1,16),'autoSeparatorOpacity':(0,1),'blockSpacing':(0,128),
              'cellSize':(0,256),'circularOuterDiameter':(0,4096),'circularInnerDiameter':(-1,4095),'circularRadialPosition':(0,100),'circularAngularOffset':(-360,360),'circularRows':(1,6),'heroOffsetX':(-600,600),'heroOffsetY':(-600,600),'carouselRadius':(80,600),'carouselIconSize':(16,128),'carouselSpacing':(0,128),'carouselDuration':(0,2000),
              'runningLength':(1,100),'runningThickness':(1,8),'runningOpacity':(0,1)}
    for group in ('appearance', 'behavior'):
        for key, val in result[group].items():
            if key in ranges:
                low, high = ranges[key]
                if isinstance(val, bool) or not isinstance(val, (int, float)) or not low <= val <= high:
                    raise ValueError(f'Invalid {key}: {val}')
                if key not in ('opacity','autoSeparatorOpacity','runningOpacity') and not isinstance(val, int):
                    raise ValueError(f'{key} must be integer')
    for key in ('background', 'foreground', 'accent'):
        if not isinstance(result['appearance'][key], str) or not re.fullmatch(r'#[0-9a-fA-F]{6}', result['appearance'][key]):
            raise ValueError(f'Invalid color: {key}')
    decorations.validate(result['appearance']['decorations'])
    b = result['behavior']
    for group,key,values in (('appearance','circularBackgroundShape',('disc','ring')),('appearance','displayMode',('grid','linear','circular')),('appearance','carouselUnit',('icon','row')),('appearance','circularPosition',('center','right','left','top','bottom')),('appearance','side',('right','left','top','bottom')),('appearance','lengthMode',('full','grid','custom')),
                             ('appearance','alignment',('start','center','end')),('behavior','errorMode',('indicator','full','log')),('behavior','launchMode',('always','focus','focus-shift'))):
        if result[group][key] not in values: raise ValueError('Invalid '+key)
    for key in ('autoSeparatorColor','runningColor','borderColor'):
        color=result['appearance'][key]
        if not isinstance(color,str) or (color and not re.fullmatch(r'#[0-9a-fA-F]{6}',color)): raise ValueError('Invalid '+key)
    if result['appearance']['runningAutoColor'] is False and not result['appearance']['runningColor']: raise ValueError('Вкажіть ручний колір індикатора #rrggbb.')
    if b['edgeStart'] >= b['edgeEnd']:
        raise ValueError('Activation zone start must precede end')
    for key in ('arcBoundarySeparators','carouselRotateIcons','carouselLoop','carouselBackground','autoTheme', 'followBarStyle','autoSeparators','showRunning','runningAutoColor','borderVisible'):
        if not isinstance(result['appearance'][key], bool):
            raise ValueError(f'Invalid boolean {key}')
    for key in ('autostart', 'blockFullscreen','activationFollowsPanel','rememberPage'):
        if not isinstance(b[key], bool):
            raise ValueError(f'Invalid boolean {key}')
    for key in ('toggleKey', 'settingsKey'):
        b[key] = normalize_shortcut(b[key])
    if b['toggleKey'] == b['settingsKey']:
        raise ValueError('Shortcuts must differ')
    outer=result['appearance']['circularOuterDiameter'];inner=result['appearance']['circularInnerDiameter']
    if outer and outer<64:raise ValueError('Зовнішній діаметр: 0 (авто) або від64 px.')
    if outer and inner>=outer:raise ValueError('Внутрішній діаметр має бути меншим за зовнішній.')
    styles=result['appearance']['modeStyles']
    mode_keys={
        'linear':{'carouselUnit','carouselIconSize','carouselSpacing','carouselDuration','carouselLoop','carouselBackground'},
        'circular':{'carouselIconSize','carouselSpacing','carouselDuration','carouselLoop','carouselBackground','carouselRadius','circularPosition','circularBackgroundShape','carouselRotateIcons','circularRows','arcBoundarySeparators','heroOffsetX','heroOffsetY','circularOuterDiameter','circularInnerDiameter','circularRadialPosition','circularAngularOffset'}}
    if not isinstance(styles,dict) or styles.keys()-mode_keys.keys():raise ValueError('Invalid modeStyles')
    for mode,overrides in styles.items():
        if not isinstance(overrides,dict) or overrides.keys()-mode_keys[mode]:raise ValueError('Invalid mode style fields')
        probe=copy.deepcopy(result['appearance']);probe['modeStyles']={};probe.update(overrides)
        validate({'appearance':probe})
    presets=value.get('stylePresets',[])
    if not isinstance(presets,list) or len(presets)>32:raise ValueError('Invalid style presets')
    ids=set();names=set();result['stylePresets']=[]
    for preset in presets:
        if not isinstance(preset,dict) or set(preset)!={'id','name','appearance'}:raise ValueError('Invalid style preset')
        identifier=preset['id'];name=preset['name']
        if not isinstance(identifier,str) or not re.fullmatch(r'[A-Za-z0-9_-]{1,100}',identifier) or identifier in ids:raise ValueError('Invalid style preset id')
        if not isinstance(name,str) or not 1<=len(name.strip())<=100 or name.strip().casefold() in names:raise ValueError('Invalid style preset name')
        if not isinstance(preset['appearance'],dict):raise ValueError('Invalid preset appearance')
        ids.add(identifier);names.add(name.strip().casefold())
        checked=validate({'appearance':preset['appearance']})['appearance']
        result['stylePresets'].append(dict(id=identifier,name=name.strip(),appearance=checked))
    pages = value.get('pages', result['pages'])
    if not isinstance(pages,list) or not 1<=len(pages)<=24:
        raise ValueError('Потрібно від 1 до 24 сторінок.')
    page_ids=set()
    for page in pages:
        if not isinstance(page,dict) or not isinstance(page.get('id'),str) or not re.fullmatch(r'[A-Za-z0-9_-]{1,100}',page['id']) or page['id'] in page_ids:
            raise ValueError('Invalid or duplicate page id')
        page_ids.add(page['id'])
        if not isinstance(page.get('name',page['id']),str) or not 1<=len(page.get('name',page['id']).strip())<=100:
            raise ValueError('Invalid page name')
        if not isinstance(page.get('items'),list): raise ValueError('Invalid page items')
        occupied = set()
        for item in page['items']:
            if not isinstance(item, dict):
                raise ValueError('Item must be an object')
            pos = (item.get('row'), item.get('column'))
            if any(not isinstance(n, int) or isinstance(n, bool) for n in pos) or min(pos) < 0 or max(pos) > 1000 or pos in occupied:
                raise ValueError('Invalid or duplicate cell')
            occupied.add(pos)
            if item.get('kind') not in ('desktop', 'command', 'folder') or not isinstance(item.get('name'), str) or not item['name'].strip():
                raise ValueError('Invalid item name or kind')
            if not isinstance(item.get('icon', ''), str):
                raise ValueError('Icon must be a string')
            if not isinstance(item.get('customIcon', ''), str) or '\0' in item.get('customIcon', ''):
                raise ValueError('Invalid custom icon')
            key = {'desktop': 'desktopId', 'command': 'command', 'folder': 'path'}[item['kind']]
            if not isinstance(item.get(key), str) or not item[key].strip() or '\0' in item[key]:
                raise ValueError(f'Missing or invalid {key}')
            if item['kind'] == 'folder': local_path(item['path'])
            if 'decorations' in item: decorations.validate(item['decorations'])
            repeat = item.get('repeatCommand', '')
            if not isinstance(repeat,str) or '\0' in repeat or len(repeat)>8192:
                raise ValueError('Некоректна команда повторного запуску (до 8192 символів, без NUL).')
            manual = item.get('windowClass', '')
            if not isinstance(manual,str) or len(manual)>200 or any(ord(c)<32 for c in manual):
                raise ValueError('Invalid windowClass')
        separators = page.get('separators', [])
        if not isinstance(separators, list) or len(separators) > 200:
            raise ValueError('Invalid separators array (maximum 200)')
        for separator in separators:
            if not isinstance(separator, dict) or separator.get('kind') != 'separator':
                raise ValueError('Invalid separator')
            for key, default, low, high in (('position', 1, 0, 1000), ('length', 70, 1, 100),
                                            ('thickness', 1, 1, 16), ('opacity', 0.4, 0, 1), ('offset', 0, -2000, 2000)):
                number = separator.get(key, default)
                if type(number) not in (int, float) or not math.isfinite(number) or not low <= number <= high:
                    raise ValueError('Invalid separator '+key)
            color = separator.get('color', '')
            if not isinstance(color, str) or (color and not re.fullmatch(r'#[0-9a-fA-F]{6}', color)):
                raise ValueError('Invalid separator color')
            if 'autoColor' in separator and not isinstance(separator['autoColor'], bool):
                raise ValueError('Invalid separator autoColor')
            if separator.get('autoColor') is False and not color:
                raise ValueError('Для ручного кольору перегородки вкажіть #rrggbb.')
            if 'id' in separator and (not isinstance(separator['id'], str) or not re.fullmatch(r'[A-Za-z0-9_-]{1,100}', separator['id'])):
                raise ValueError('Invalid separator id')
            for key,default,low,high in (('fontSize',14,6,48),('textGap',6,0,48),('textOpacity',1,0,1)):
                number=separator.get(key,default)
                if type(number) not in (int,float) or not math.isfinite(number) or not low<=number<=high: raise ValueError('Invalid separator '+key)
            if not isinstance(separator.get('text',''),str) or len(separator.get('text',''))>256 or '\0' in separator.get('text',''): raise ValueError('Invalid separator text')
            if type(separator.get('bold',True)) is not bool: raise ValueError('Invalid separator bold')
            for key,values,default in (('displayMode',('line','lineText','text'),'line'),('textAlign',('left','center','right'),'center'),('textColorRole',('accent','foreground','custom'),'accent')):
                if separator.get(key,default) not in values: raise ValueError('Invalid separator '+key)
            text_color=separator.get('textColor','')
            if not isinstance(text_color,str) or (text_color and not re.fullmatch(r'#[0-9a-fA-F]{6}',text_color)): raise ValueError('Invalid separator textColor')
            if separator.get('textColorRole')=='custom' and not text_color: raise ValueError('Вкажіть власний колір тексту #rrggbb.')
        ids = [separator['id'] for separator in separators if 'id' in separator]
        if len(ids) != len(set(ids)): raise ValueError('Duplicate separator id')
    if 'startPageId' not in value.get('behavior',{}): b['startPageId']=pages[0]['id']
    if not isinstance(b['startPageId'],str) or b['startPageId'] not in page_ids: raise ValueError('Початкова сторінка не існує.')
    result['pages'] = copy.deepcopy(pages)
    return result


def migrate_separators(config):
    """Add deterministic legacy IDs in memory; persist only on explicit save."""
    config = copy.deepcopy(config)
    for page in config['pages']:
        page.setdefault('name','Головна' if page['id']=='main' else page['id'])
        existing = {s['id'] for s in page.get('separators', []) if s.get('id')}
        for index, separator in enumerate(page.get('separators', [])):
            if 'id' not in separator:
                seed = str(index)+':'+json.dumps(separator, sort_keys=True, ensure_ascii=False)
                identifier = 'sep-'+uuid.uuid5(uuid.NAMESPACE_URL, seed).hex
                attempt = 0
                while identifier in existing:
                    attempt += 1
                    identifier = 'sep-'+uuid.uuid5(uuid.NAMESPACE_URL, seed+':'+str(attempt)).hex
                separator['id'] = identifier; existing.add(identifier)
            separator.setdefault('autoColor', not bool(separator.get('color')))
    return config


def local_path(value):
    """Decode local dialog URLs once; literal paths retain %, #, ?, spaces and Unicode."""
    if not isinstance(value, str) or not value or '\0' in value:
        raise ValueError('Вкажіть шлях до локальної папки або файлу.')
    if value.startswith('file:'):
        url = urlsplit(value)
        if url.netloc not in ('', 'localhost') or url.query or url.fragment:
            raise ValueError('Потрібен локальний file URL без параметрів.')
        value = unquote(url.path)
    path = Path(value).expanduser()
    if not path.is_absolute() or '\0' in str(path):
        raise ValueError('Вкажіть абсолютний шлях або шлях, що починається з ~/ .')
    return path


def import_icon(value):
    if not value: return ''
    if value.startswith('icons/'):
        if not re.fullmatch(r'icons/[0-9a-f]{64}\.(png|svg|jpg|xpm)', value):
            raise ValueError('Некоректне посилання на збережену іконку.')
        if (ROOT/'icons').is_symlink(): raise ValueError('Каталог іконок не може бути symlink.')
        path = ROOT/value
        if not path.is_file() or path.is_symlink():
            raise ValueError('Збережена іконка недоступна: '+value)
        return value
    if not value.startswith(('/', '~/', 'file:')):
        if not re.fullmatch(r'[\w.+-]+', value):
            raise ValueError('Вкажіть назву системної іконки або локальний файл PNG, SVG, JPG.')
        return value
    path = local_path(value)
    extension = path.suffix.lower().removeprefix('.')
    if extension == 'jpeg': extension = 'jpg'
    if extension not in ('png', 'svg', 'jpg', 'xpm'):
        raise ValueError('Підтримуються PNG, SVG, JPG та системний XPM.')
    try:
        with path.open('rb') as stream: data = stream.read(10*1024*1024+1)
    except OSError as error:
        raise ValueError('Не вдалося прочитати іконку: '+str(path)) from error
    if not data or len(data) > 10*1024*1024:
        raise ValueError('Іконка порожня або перевищує 10 MiB.')
    if extension == 'svg':
        try:
            if b'<!DOCTYPE' in data.upper() or ET.fromstring(data).tag.rsplit('}', 1)[-1] != 'svg':
                raise ValueError('Некоректний SVG.')
        except ET.ParseError as error: raise ValueError('Некоректний SVG.') from error
    elif extension == 'xpm':
        if not data.lstrip().startswith((b'/* XPM */', b'! XPM2')): raise ValueError('Некоректний XPM.')
    elif not data.startswith(b'\x89PNG\r\n\x1a\n' if extension == 'png' else b'\xff\xd8\xff'):
        raise ValueError('Формат іконки не відповідає розширенню.')
    directory = ROOT/'icons'
    if directory.is_symlink(): raise ValueError('Каталог іконок не може бути symlink.')
    directory.mkdir(parents=True, exist_ok=True)
    filename = hashlib.sha256(data).hexdigest()+'.'+extension
    destination = directory/filename
    if destination.is_symlink(): raise ValueError('Файл іконки не може бути symlink.')
    if not destination.exists():
        fd, temporary = tempfile.mkstemp(dir=directory, prefix='.icon-')
        try:
            with os.fdopen(fd, 'wb') as stream:
                stream.write(data); stream.flush(); os.fsync(stream.fileno())
            os.replace(temporary, destination)
        finally:
            if os.path.exists(temporary): os.unlink(temporary)
    return 'icons/'+filename


def prepare_icons(config):
    config = migrate_separators(config)
    for page in config['pages']:
        for item in page['items']:
            if item.get('customIcon'): item['customIcon'] = import_icon(item['customIcon'])
            if item['kind'] == 'folder': item['path'] = str(local_path(item['path']))
    for owner,key in decorations.asset_refs(config):
        ref=import_icon(owner[key])
        backup_archive.checked_icon(ref,backup_archive.read_regular(ROOT/ref,backup_archive.MAX_ICON))
        owner[key]=ref
    return config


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
    return migrate_separators(validate(json.loads(path.read_text(encoding='utf-8'))))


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
    if css_path.is_file() and not shell and not user_shell and not (CONFIG/'omarchy/shell.json').is_file():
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
    ('SUPER + ALT + Z', 'SUPER + ALT + F10'),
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


def owned_command_action(argument):
    try:
        command = shlex.split(argument)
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
    if len(command) != 2 or command[1] not in ('toggle', 'settings', 'start'):
        return False
    executable = command[0].replace('${HOME}/', str(Path.home())+'/').replace('$HOME/', str(Path.home())+'/')
    if executable == 'omarchy-sidebar':
        executable = shutil.which(executable) or ''
    candidates = [Path.home()/'.local/bin/omarchy-sidebar', Path.home()/'.local/share/omarchy-sidebar/scripts/omarchy-sidebar',
                  Path(__file__).resolve().parent/'omarchy-sidebar']
    if executable and any(Path(executable).expanduser().resolve() == p.resolve() for p in candidates):
        return command[1]
    return None


LUA_LEGACY_DESCRIPTION = 'Omarchy Sidebar'
LUA_STRING = r'"(?:[^"\\]|\\.)*"'
LUA_BIND = re.compile(rf'o\.bind\(\s*({LUA_STRING})\s*,\s*({LUA_STRING})\s*,\s*({LUA_STRING})\s*\)')
LUA_NATIVE_BIND = re.compile(rf'hl\.bind\(\s*({LUA_STRING})\s*,\s*hl\.dsp\.exec_cmd\(\s*({LUA_STRING})\s*\)\s*,\s*\{{\s*description\s*=\s*({LUA_STRING})\s*\}}\s*\)')
LUA_AUTOSTART = re.compile(rf'o\.launch_on_start\(\s*({LUA_STRING})\s*\)')
LUA_SOURCE = re.compile(rf'\s*dofile\(\s*({LUA_STRING})\s*\)\s*')
LUA_LONG_STRING_OPEN = re.compile(r'\[(=*)\[')


def binding_description(action):
    return f'Omarchy Sidebar [org.omarchy.Sidebar/{action}]'


def shortcut_chord(shortcut):
    parts = normalize_shortcut(shortcut).split(' + ')
    return sum(MODIFIERS[part] for part in parts[:-1]), parts[-1]


def binding_chord(binding):
    mask, key = binding.get('modmask'), binding.get('key')
    if type(mask) is not int or not isinstance(key, str):
        return None
    return mask, key.upper()


def lua_code_position(text, position):
    """Reject a marker hidden inside a Lua string/comment; no code is evaluated."""
    index = 0
    while index < position:
        if text[index] in ('"', "'"):
            quote = text[index]; index += 1
            while index < len(text) and text[index] != quote:
                index += 2 if text[index] == '\\' else 1
            index += 1
        else:
            comment = text.startswith('--', index)
            start = index + 2 if comment else index
            long = LUA_LONG_STRING_OPEN.match(text, start)
            if long:
                closing = ']' + long[1] + ']'
                end = text.find(closing, long.end())
                if end < 0: return False
                index = end + len(closing)
            elif comment:
                end = text.find('\n', index)
                if end < 0: return False
                index = end + 1
            else:
                index += 1
        if index > position: return False
    return index == position


def managed_lua_records():
    """Read only our declarative generated subset, never execute Lua or callback IDs.

    IPC hides the callback body. Ownership needs an installed marker, the exact
    configured include, stored keys, and launcher/action declarations in the owned file.
    Any drift or additional executable Lua makes this evidence insufficient.
    """
    marker, generated, main = ROOT/'installed', ROOT/'hyprland.lua', CONFIG/'hypr/hyprland.lua'
    if any(not path.is_file() or path.is_symlink() for path in (marker, generated, main)):
        return {}
    try:
        config = validate(json.loads((ROOT/'config.json').read_text(encoding='utf-8')))
        text = main.read_text(encoding='utf-8')
        begin, end = '-- BEGIN omarchy-sidebar', '-- END omarchy-sidebar'
        if text.count(begin) != 1 or text.count(end) != 1:
            return {}
        block = re.search(r'^' + re.escape(begin) + r'\n(.*?)^' + re.escape(end) + r'(?:\n|$)', text, re.M | re.S)
        if not block or not lua_code_position(text, block.start()):
            return {}
        source = LUA_SOURCE.fullmatch(block[1])
        if not source or Path(json.loads(source[1])).resolve() != generated.resolve():
            return {}
        records, actions, autostart = {}, set(), False
        keys = dict(toggle=config['behavior']['toggleKey'], settings=config['behavior']['settingsKey'])
        for raw in generated.read_text(encoding='utf-8').splitlines():
            line = raw.strip()
            if not line:
                continue
            if line.startswith('--'):
                if re.match(r'--\s*\[=*\[', line): return {}
                continue
            legacy, native, start = LUA_BIND.fullmatch(line), LUA_NATIVE_BIND.fullmatch(line), LUA_AUTOSTART.fullmatch(line)
            if legacy or native:
                if legacy:
                    shortcut, description, command = (json.loads(value) for value in legacy.groups())
                else:
                    shortcut, command, description = (json.loads(value) for value in native.groups())
                action = owned_command_action(command)
                if (action not in keys or action in actions or normalize_shortcut(shortcut) != keys[action]
                        or description not in (LUA_LEGACY_DESCRIPTION, binding_description(action))):
                    return {}
                chord = shortcut_chord(shortcut)
                if chord in records:
                    return {}
                actions.add(action)
                records[chord] = dict(action=action, description=description)
            elif start and not autostart and owned_command_action(json.loads(start[1])) == 'start':
                autostart = True
            else:
                return {}
        if actions != {'toggle', 'settings'}:
            return {}
        return records
    except (OSError, ValueError, TypeError, KeyError):
        return {}


def plain_global_lua_binding(binding):
    if binding.get('dispatcher') != '__lua' or binding.get('submap', '') != '' or binding.get('keycode', 0) != 0:
        return False
    flags = ('locked', 'mouse', 'release', 'repeat', 'longPress', 'non_consuming',
             'auto_consuming', 'catch_all', 'submap_universal', 'allow_input_capture')
    # Hyprland 0.56.2 emits submap_universal as the STRING "false" in JSON.
    return all(binding.get(flag, False) in (False, 0, 'false', '0') for flag in flags)


def verified_lua_bindings(binds):
    records = managed_lua_records()
    verified = set()
    for chord, record in records.items():
        matches = [binding for binding in binds if binding_chord(binding) == chord]
        if len(matches) != 1:
            continue  # Two opaque callbacks on one chord cannot be attributed safely.
        binding = matches[0]
        if (plain_global_lua_binding(binding)
                and binding.get('description') == record['description']):
            verified.add((chord, record['description']))
    # A partial pair is not enough evidence for opaque callbacks.
    return verified if len(verified) == len(records) else set()


def lua_binding_report(binds):
    """Read-only evidence for opaque bindings; never expose or invoke callback bodies."""
    records, owners = managed_lua_records(), verified_lua_bindings(binds)
    return dict(provenanceVerified=bool(records), pairVerified=bool(owners),
                source=str(ROOT/'hyprland.lua'), bindings=[dict(
                    modmask=chord[0], key=chord[1], action=record['action'],
                    description=record['description'], activeMatches=[dict(
                        dispatcher=binding.get('dispatcher'), description=binding.get('description'),
                        globalPlain=plain_global_lua_binding(binding))
                        for binding in binds if binding_chord(binding) == chord])
                    for chord, record in records.items()])


def keyboard_warnings(config, options):
    # XKB layout switching can consume a modifier before Hyprland matches the bind.
    if 'grp:alt_shift_toggle' not in options.split(','):
        return []
    return [f'{config["behavior"][key]}: XKB grp:alt_shift_toggle consumes Alt/Shift; '
            'this shortcut may not fire. Preserve Sidebar keys by choosing another layout switch '
            '(for example grp:alts_toggle), or explicitly choose another Sidebar shortcut.'
            for key in ('toggleKey', 'settingsKey')
            if {'ALT', 'SHIFT'} <= set(normalize_shortcut(config['behavior'][key]).split(' + ')[:-1])]


def read_keyboard_options():
    result = subprocess.run(['hyprctl', '-j', 'getoption', 'input:kb_options'],
                            capture_output=True, text=True, timeout=5)
    if result.returncode: raise RuntimeError('Cannot inspect XKB options: '+(result.stderr or result.stdout).strip())
    response = json.loads(result.stdout)
    options = response.get('str') if isinstance(response, dict) else None
    if not isinstance(options, str): raise ValueError('Invalid input:kb_options response')
    return options


def owned_binding(binding, lua_owners=None):
    if binding.get('dispatcher') == '__lua':
        if not isinstance(binding.get('description'), str):
            return False
        signature = (binding_chord(binding), binding.get('description'))
        return bool(lua_owners) and plain_global_lua_binding(binding) and signature in lua_owners
    if binding.get('dispatcher') not in ('exec', 'execr'):
        return False
    return owned_command_action(binding.get('arg', '')) in ('toggle', 'settings')


def shortcut_collisions(shortcut, binds, lua_owners=None):
    if lua_owners is None:
        lua_owners = verified_lua_bindings(binds)
    mask, key = shortcut_chord(shortcut)
    return [binding for binding in binds
            if binding.get('modmask') == mask
            and str(binding.get('key', '')).upper() == key
            and not owned_binding(binding, lua_owners)]


def available_shortcuts(binds, lua_owners=None):
    if lua_owners is None:
        lua_owners = verified_lua_bindings(binds)
    return [pair for pair in SHORTCUT_PAIRS
            if all(not shortcut_collisions(shortcut, binds, lua_owners) for shortcut in pair)]


def check_conflicts(config, binds=None):
    """Refuse collisions; never unbind or select replacements automatically."""
    if binds is None:
        binds = read_bindings()
    lua_owners = verified_lua_bindings(binds)
    conflicts = []
    opaque_conflict = False
    for name in ('toggleKey', 'settingsKey'):
        shortcut = config['behavior'][name]
        for binding in shortcut_collisions(shortcut, binds, lua_owners):
            dispatcher = binding.get('dispatcher', 'unknown dispatcher')
            description = binding.get('description', '')
            opaque_conflict = opaque_conflict or dispatcher == '__lua'
            conflicts.append(f'{shortcut}: {dispatcher} {binding.get("arg", "")} {description}'.strip())
    if conflicts:
        message = 'Shortcut conflict(s):\n  ' + '\n  '.join(conflicts)
        if opaque_conflict:
            message += ('\nOpaque Lua callback: ownership was not established from the installed marker, '
                        'saved keys, managed include/commands, and unique global bindings. '
                        f'Inspect {ROOT / "hyprland.lua"} before changing your shortcuts. '
                        'Numeric callback IDs and descriptions alone are not proof.')
            message += '\nLua ownership evidence: '+json.dumps(lua_binding_report(binds), ensure_ascii=False)
            message += ('\nIf you created a temporary binding with hyprctl eval, a normal hyprctl reload '
                        'rebuilds bindings from saved files. Review any other temporary changes before '
                        'reloading, then check hyprctl configerrors and retry; no unbind was performed.')
        pairs = available_shortcuts(binds, lua_owners)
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
    try:
        for warning in keyboard_warnings(config, read_keyboard_options()):
            print('Warning: '+warning, file=sys.stderr)
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        # Extra diagnostics must not prevent a safe update when binds were inspected.
        print('Warning: keyboard layout diagnostics unavailable: '+str(error), file=sys.stderr)


def print_shortcuts():
    binds = read_bindings()
    lua_owners = verified_lua_bindings(binds)
    for shortcut in (DEFAULT['behavior']['toggleKey'], DEFAULT['behavior']['settingsKey']):
        collisions = shortcut_collisions(shortcut, binds, lua_owners)
        print(f'{shortcut}: ' + ('occupied' if collisions else 'available in current keysym bindings'))
        for binding in collisions:
            print(f'  {binding.get("dispatcher", "unknown dispatcher")} {binding.get("arg", "")}')
    pairs = available_shortcuts(binds, lua_owners)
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
            lines = [f'hl.bind({json.dumps(config["behavior"][key], ensure_ascii=False)}, hl.dsp.exec_cmd({json.dumps(shlex_command(launcher, action), ensure_ascii=False)}), {{ description = {json.dumps(binding_description(action))} }})'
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
    return launching.spawn(application_command(raw),'Команда',str(ROOT))


def launch_desktop(desktop_id):
    """Use GIO for Desktop Entry field codes, Terminal and D-Bus activation."""
    roots = [Path(os.environ.get('XDG_DATA_HOME', str(Path.home() / '.local/share')))]
    roots.extend(Path(p) for p in os.environ.get('XDG_DATA_DIRS', '/usr/local/share:/usr/share').split(':') if p)
    for root in roots:
        applications = root / 'applications'
        for path in sorted(applications.rglob('*.desktop')):
            identifier = str(path.relative_to(applications)).replace('/', '-')
            if identifier == desktop_id or identifier.removesuffix('.desktop') == desktop_id:
                if not os.access(path,os.R_OK): raise ValueError('Немає дозволу на читання Desktop Entry: '+str(path))
                return launching.spawn(application_command(['gio','launch',str(path)]),desktop_id,str(ROOT))
    raise ValueError('Desktop entry no longer exists: ' + desktop_id)


def launch_folder(value):
    path = local_path(value)
    if not path.is_dir() or not os.access(path, os.R_OK | os.X_OK):
        raise ValueError('Папка недоступна або немає дозволу на читання: '+str(path))
    return launching.spawn(application_command(['gio','open',path.as_uri()]),'Папка '+str(path),str(ROOT))


def write_changed(path, content):
    if path.exists() and path.read_text(encoding='utf-8') == content:
        return
    backup(path)
    atomic(path, content)


def write_config(config):
    write_changed(ROOT / 'config.json', json.dumps(config, ensure_ascii=False, indent=2) + '\n')


def archive_api():
    return SimpleNamespace(ROOT=ROOT,load=load,validate=validate,local_path=local_path,backup=backup,
                           handle=handle,check_conflicts=check_conflicts,atomic=atomic,theme=theme,read_bindings=read_bindings,
                           verified_lua_bindings=verified_lua_bindings,owned_binding=owned_binding,
                           shortcut_chord=shortcut_chord,binding_chord=binding_chord,owned_command_action=owned_command_action)


def last_page(config):
    try:
        with (ROOT/'session.json').open() as stream: state=json.loads(stream.read(4096))
        identifier=state.get('pageId') if isinstance(state,dict) else None
        if isinstance(identifier,str) and identifier in {p['id'] for p in config['pages']}: return identifier
    except (OSError,ValueError): pass
    return config['behavior']['startPageId']


def handle(request):
    if not isinstance(request, dict) or request.get('action') not in ('load', 'save', 'launch','page-state','diagnostics','archive-preview','archive-export','archive-import','save-log','restart-runtime'):
        raise ValueError('Unknown backend action')
    action=request['action'];value=request.get('config')
    if action=='diagnostics': return dict(action=action,diagnostics=diagnostics.report(archive_api()))
    if action=='archive-preview': return dict(action=action,archive=backup_archive.preview(value['path'],archive_api()))
    if action=='archive-export': return dict(action=action,archive=backup_archive.export(value['path'],archive_api(),allow_commands=value.get('includeCommands') is True))
    if action=='archive-import': return backup_archive.apply(value['path'],value['fingerprint'],archive_api())
    if action=='save-log':
        diagnostics.export_log(value['path'],archive_api());return dict(action=action)
    if action=='restart-runtime':
        import runtime
        runtime.schedule_restart();return dict(action=action)
    if action=='page-state':
        config=load()
        if value.get('pageId') not in {p['id'] for p in config['pages']}: raise ValueError('Unknown page')
        if config['behavior']['rememberPage']: atomic(ROOT/'session.json',json.dumps(dict(pageId=value['pageId'])))
        return dict(action=action)
    launch_id=None
    if request['action'] == 'launch':
        item = request['config']
        if item.get('kind', 'desktop') == 'command': launch_id=launch_command(item['command'])
        elif item.get('kind') == 'folder': launch_id=launch_folder(item['path'])
        elif item.get('kind', 'desktop') == 'desktop': launch_id=launch_desktop(item['desktopId'])
        else: raise ValueError('Декоративний елемент не можна запустити.')
    if request['action'] == 'save':
        config = prepare_icons(validate(request['config']))
        previous = load()
        keys = ('toggleKey', 'settingsKey', 'autostart')
        changed = any(config['behavior'][key] != previous['behavior'][key] for key in keys)
        if (ROOT / 'installed').exists() and changed:
            integrate(config, persist=True)
        else:
            write_config(config)
    config=load()
    return {'config': config, 'lastPageId':last_page(config),'unavailableFolders':diagnostics.unavailable_folders(config,local_path), 'theme': theme(), 'action': request['action'], 'iconRoot': ROOT.as_uri()+'/',
            'launchId':launch_id,'events':launching.drain(str(ROOT))}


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
        binds = read_bindings()
        checks['luaBindings'] = lua_binding_report(binds)
        check_conflicts(config, binds)
        result = subprocess.run(['hyprctl', 'configerrors'], capture_output=True, text=True, timeout=5)
        if result.returncode or result.stdout.strip() not in ('', 'ok'):
            raise RuntimeError(result.stdout.strip() or result.stderr.strip() or 'hyprctl failed')
        checks['hyprland'] = 'ok (IPC accessible, no shortcut conflicts or config errors)'
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        checks['hyprland'] = str(error)
    if config is not None:
        try:
            checks['keyboardWarnings'] = keyboard_warnings(config, read_keyboard_options())
        except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
            checks['keyboardWarnings'] = str(error)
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
