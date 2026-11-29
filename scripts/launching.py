"""Nonblocking launch supervision. No timeout and no application-owned pipes."""
from collections import deque
import subprocess
import sys
import tempfile
import threading
import uuid

_events = deque(maxlen=128)
_lock = threading.Lock()


def spawn(command, label, context):
    identifier=uuid.uuid4().hex
    spool=tempfile.TemporaryFile(mode='w+b')
    try:
        child=subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                               stderr=spool, start_new_session=True, close_fds=True)
    except Exception:
        spool.close()
        raise
    print(f'launch accepted id={identifier} pid={child.pid} command={command!r}',file=sys.stderr,flush=True)
    def reap():
        try:
            code=child.wait()
            spool.seek(0); details=spool.read(8192).decode('utf-8',errors='replace').strip()
            print(f'launch completed id={identifier} pid={child.pid} returncode={code} stderr={details!r}',file=sys.stderr,flush=True)
            if code:
                with _lock:
                    _events.append(dict(context=context,launchId=identifier,error=f'{label}: запускник завершився з кодом {code}'+('\n'+details if details else '')))
        finally: spool.close()
    threading.Thread(target=reap,daemon=True,name='launch-'+identifier[:8]).start()
    return identifier


def drain(context):
    with _lock:
        result=[event for event in _events if event['context']==context]
        remaining=[event for event in _events if event['context']!=context]
        _events.clear(); _events.extend(remaining)
    return result
