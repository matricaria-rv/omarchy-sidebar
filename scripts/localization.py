"""Shared JSON catalogs for terminal messages; GUI translates at display time."""
from functools import lru_cache
import json
import os
from pathlib import Path
import re

CATALOGS = Path(__file__).resolve().parents[1] / 'qml/locales'


def system_language(environment=None):
    env = os.environ if environment is None else environment
    locale = env.get('LC_ALL') or env.get('LC_MESSAGES') or env.get('LANG', '')
    return 'uk' if re.match(r'^uk(?:[_.@-]|$)', locale, re.I) else 'en'


def language():
    try:
        root = Path(os.environ.get('XDG_CONFIG_HOME', str(Path.home()/'.config')))
        with (root/'omarchy-sidebar/config.json').open(encoding='utf-8') as stream:
            value = json.load(stream).get('behavior', {}).get('language', 'auto')
        if value in ('en', 'uk'):
            return value
    except (OSError, ValueError, AttributeError):
        pass
    return system_language()


@lru_cache(maxsize=2)
def catalog(locale):
    try:
        return json.loads((CATALOGS/(locale+'.json')).read_text(encoding='utf-8'))
    except (OSError, ValueError):
        return {}


@lru_cache(maxsize=2)
def templates(locale):
    result = []
    for source, target in catalog(locale).items():
        if '{0}' not in source:
            continue
        indices = []
        def capture(match):
            indices.append(int(match[1]))
            return r'([\s\S]*?)'
        pattern = re.sub(r'\\\{(\d+)\\\}', capture, re.escape(source))
        result.append((source, re.compile('^'+pattern+'$'), indices, target))
    return sorted(result, key=lambda row:len(re.sub(r'\{\d+\}', '', row[0])), reverse=True)


def translate(value, locale=None):
    """Interpolate opaque values once, without translating paths or user names."""
    text = str(value)
    locale = locale or language()
    direct = catalog(locale).get(text)
    if direct is not None:
        return direct
    for _, pattern, indices, target in templates(locale):
        match = pattern.fullmatch(text)
        if match:
            values = dict(zip(indices, match.groups()))
            return re.sub(r'\{(\d+)\}', lambda m: values[int(m[1])], target)
    return text
