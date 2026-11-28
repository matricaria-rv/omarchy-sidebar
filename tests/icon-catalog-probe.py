"""Synthetic streamed metadata for the real virtualized QML picker smoke test."""
import json
import os
from pathlib import Path

path = Path(os.environ['SIDEBAR_SMOKE_PNG']).as_uri()
entries = [dict(name=name, category=category, path=path, theme='probe') for name, category in
           [('folder-picker-probe','folders'), ('probe-drive','devices'), ('probe-text','documents'),
            ('probe-copy','actions'), ('probe-status','other')]]
entries += [dict(name=f'probe-app-{index:04}', category='applications', path=path, theme='probe') for index in range(995)]
for index in range(0, len(entries), 128):
    print(json.dumps(dict(icons=entries[index:index+128], done=False, theme='probe')), flush=True)
print(json.dumps(dict(icons=[], done=True, theme='probe')), flush=True)
