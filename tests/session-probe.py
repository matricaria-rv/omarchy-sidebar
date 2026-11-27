import json
import os
from pathlib import Path
import sys
import time

mode = sys.argv[1]
marker = Path(os.environ['SIDEBAR_SESSION_MARKER'])
count = int(marker.read_text()) + 1 if marker.exists() else 1
marker.write_text(str(count))
for line in sys.stdin:
    request = json.loads(line)
    if mode == 'always' or (mode == 'once' and count == 1): sys.exit(7)
    if mode == 'hang': time.sleep(10)
    print(json.dumps(dict(action=request['action'], config=dict(version=1), theme={})), flush=True)
