"""Portable, bounded ZIP snapshots. Never extractall or execute archive content."""
import copy
import decorations
from datetime import datetime, timezone
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import subprocess
import tempfile
import zipfile
import zlib

FORMAT_VERSION = 1
APP_VERSION = '0.5.1'
MAX_ARCHIVE = 64*1024*1024
MAX_TOTAL = 128*1024*1024
MAX_ICON = 10*1024*1024
MAX_CONFIG = 2*1024*1024
MAX_FILES = 512
ICON_REF = re.compile(r'icons/([0-9a-f]{64})\.(png|svg|jpg|xpm)')


def read_regular(path,limit):
    descriptor=os.open(path,os.O_RDONLY|os.O_NONBLOCK|os.O_CLOEXEC)
    with os.fdopen(descriptor,'rb') as stream:
        info=os.fstat(stream.fileno())
        if not stat.S_ISREG(info.st_mode): raise ValueError('Потрібен звичайний файл.')
        if info.st_size>limit: raise ValueError('Файл перевищує допустимий розмір.')
        data=stream.read(limit+1)
        if len(data)>limit: raise ValueError('Файл перевищує допустимий розмір.')
        return data


def checked_icon(name, data):
    import xml.etree.ElementTree as ET
    match=ICON_REF.fullmatch(name)
    if not match or not 0<len(data)<=MAX_ICON or hashlib.sha256(data).hexdigest()!=match[1]:
        raise ValueError('Некоректна назва, hash або розмір іконки.')
    extension=match[2]
    if extension=='svg':
        probe=data
        for prefix,encoding in ((b'\xff\xfe\0\0','utf-32'),(b'\0\0\xfe\xff','utf-32'),(b'\xff\xfe','utf-16'),(b'\xfe\xff','utf-16'),(b'<\0\0\0','utf-32-le'),(b'\0\0\0<','utf-32-be'),(b'<\0','utf-16-le'),(b'\0<','utf-16-be')):
            if data.startswith(prefix):
                try: probe=data.decode(encoding).encode('utf-8')
                except UnicodeError as error: raise ValueError('Некоректне кодування SVG.') from error
                break
        if any(marker in probe.upper() for marker in (b'<!DOCTYPE',b'<!ENTITY',b'<?XML-STYLESHEET')): raise ValueError('Небезпечний SVG.')
        try: root=ET.fromstring(data)
        except ET.ParseError as error: raise ValueError('Некоректний SVG.') from error
        if root.tag.rsplit('}',1)[-1]!='svg': raise ValueError('Некоректний SVG.')
        for node in root.iter():
            if node.tag.rsplit('}',1)[-1] in ('script','foreignObject'): raise ValueError('Небезпечний SVG.')
            if node.tag.rsplit('}',1)[-1]=='style':
                text=node.text or ''
                if '@import' in text.lower() or any(not url.strip(" \"'").startswith('#') for url in re.findall(r'url\(([^)]+)\)',text,re.IGNORECASE)): raise ValueError('Зовнішній CSS у SVG.')
            for key,value in node.attrib.items():
                if key.rsplit('}',1)[-1].lower().startswith('on'): raise ValueError('Небезпечний SVG.')
                if key.rsplit('}',1)[-1]=='href' and not (value.startswith('#') or value.startswith(('data:image/png;base64,','data:image/jpeg;base64,'))): raise ValueError('Зовнішнє посилання в SVG.')
                for url in re.findall(r'url\(([^)]+)\)',value,re.IGNORECASE):
                    if not url.strip(' \"\'').startswith('#'): raise ValueError('Зовнішнє посилання в SVG.')
    else:
        valid=data.lstrip().startswith((b'/* XPM */',b'! XPM2')) if extension=='xpm' else data.startswith(b'\x89PNG\r\n\x1a\n' if extension=='png' else b'\xff\xd8\xff')
        if not valid: raise ValueError('Некоректний формат іконки.')


def destination(path,backend):
    target=backend.local_path(str(path));resolved=target.resolve();root=backend.ROOT.resolve()
    if resolved in {root/name for name in ('config.json','session.json','installed','hyprland.lua','hyprland.conf')} or resolved.is_relative_to(root/'icons'):
        raise ValueError('Не можна перезаписувати керовані файли Sidebar експортом.')
    return target



def read_archive(path, backend):
    raw=read_regular(backend.local_path(str(path)),MAX_ARCHIVE)
    if len(raw)>MAX_ARCHIVE: raise ValueError('Архів перевищує 64 MiB.')
    fingerprint=hashlib.sha256(raw).hexdigest()
    try:
        with zipfile.ZipFile(io.BytesIO(raw)) as archive:
            infos=archive.infolist()
            if not 2<=len(infos)<=MAX_FILES: raise ValueError('Некоректна кількість файлів архіву.')
            members={};total=0;seen=set()
            for info in infos:
                if info.compress_type not in (zipfile.ZIP_STORED,zipfile.ZIP_DEFLATED): raise ValueError('Підтримуються ZIP Store/Deflate.')
                name=info.filename
                if (name!=info.orig_filename or name in seen or '\\' in name or any(ord(c)<32 for c in name)
                    or name.startswith('/') or any(p in ('..','.') for p in name.split('/'))
                    or stat.S_ISLNK(info.external_attr>>16) or info.flag_bits&1):
                    raise ValueError('Небезпечний шлях, symlink або дублікат у ZIP.')
                seen.add(name)
                if info.is_dir():
                    if name!='icons/' or info.file_size!=0: raise ValueError('Зайвий каталог в архіві.')
                    continue
                mode=stat.S_IFMT(info.external_attr>>16)
                if mode not in (0,stat.S_IFREG): raise ValueError('Архів містить спеціальний файл.')
                cap=MAX_CONFIG if name=='config.json' else 65536 if name=='metadata.json' else MAX_ICON if ICON_REF.fullmatch(name) else 0
                total+=info.file_size
                if cap==0 or info.file_size>cap or total>MAX_TOTAL: raise ValueError('Невідомий файл або перевищений розмір ZIP.')
                with archive.open(info) as stream: data=stream.read(cap+1)
                if len(data)>cap or len(data)!=info.file_size: raise ValueError('Некоректний розмір розпакованого файла.')
                members[name]=data
    except (zipfile.BadZipFile,NotImplementedError,RuntimeError,EOFError,zlib.error) as error:
        raise ValueError('Пошкоджений або непідтримуваний ZIP.') from error
    if not {'config.json','metadata.json'}<=members.keys(): raise ValueError('В архіві немає config.json/metadata.json.')
    try: metadata=json.loads(members['metadata.json']);config=backend.validate(json.loads(members['config.json']))
    except (UnicodeError, json.JSONDecodeError) as error: raise ValueError('Некоректний JSON архіву.') from error
    if (not isinstance(metadata,dict) or type(metadata.get('formatVersion')) is not int or metadata['formatVersion']!=FORMAT_VERSION
        or not isinstance(metadata.get('appVersion'),str) or not re.fullmatch(r'\d+\.\d+\.\d+',metadata['appVersion'])
        or not isinstance(metadata.get('createdAt'),str)):
        raise ValueError('Несумісний формат metadata.json.')
    try: datetime.fromisoformat(metadata['createdAt'].replace('Z','+00:00'))
    except ValueError as error: raise ValueError('Некоректна дата архіву.') from error
    icons={name:data for name,data in members.items() if name.startswith('icons/')}
    for name,data in icons.items(): checked_icon(name,data)
    for page in config['pages']:
        for item in page['items']:
            ref=item.get('customIcon','')
            if ref.startswith('icons/'):
                if ref not in icons: raise ValueError('В архіві немає потрібної іконки: '+ref)
            elif ref.startswith(('/', '~/', 'file:')):
                raise ValueError('Архів містить непереносне посилання на customIcon.')
            elif ref and not re.fullmatch(r'[\w.+-]+',ref): raise ValueError('Некоректна системна іконка.')
    for owner,key in decorations.asset_refs(config):
        if owner[key] not in icons: raise ValueError('В архіві немає переносного декоративного фону.')
    return config,metadata,icons,fingerprint


def summary(config,metadata,icons,fingerprint):
    items=[item for page in config['pages'] for item in page['items']]
    return dict(metadata=metadata,pages=len(config['pages']),items=len(items),icons=len(icons),
                commands=sum(item['kind']=='command' for item in items)+sum(bool(item.get('repeatCommand','').strip()) for item in items),fingerprint=fingerprint)


def preview(path,backend):
    config,metadata,icons,fingerprint=read_archive(path,backend)
    return summary(config,metadata,icons,fingerprint)


def export(path,backend,allow_commands=False):
    config=copy.deepcopy(backend.load());icons={}
    if any(item['kind']=='command' or item.get('repeatCommand','').strip() for page in config['pages'] for item in page['items']) and not allow_commands:
        raise ValueError('Експорт власних команд потребує підтвердження: вони можуть містити введені користувачем секрети.')
    assets=[(item,'customIcon') for page in config['pages'] for item in page['items'] if item.get('customIcon')]
    assets.extend(decorations.asset_refs(config))
    for owner,key in assets:
        ref=owner[key]
        if ref.startswith('icons/'):
            if not ICON_REF.fullmatch(ref): raise ValueError('Некоректне посилання іконки.')
            source=backend.ROOT/ref
        elif ref.startswith(('/', '~/', 'file:')): source=backend.local_path(ref)
        else: continue
        if source.is_symlink() or (ref.startswith('icons/') and (backend.ROOT/'icons').is_symlink()): raise ValueError('Symlink іконки не експортується.')
        data=read_regular(source,MAX_ICON)
        ext=source.suffix.lower().lstrip('.');ext='jpg' if ext=='jpeg' else ext
        name='icons/'+hashlib.sha256(data).hexdigest()+'.'+ext
        checked_icon(name,data);icons[name]=data;owner[key]=name
    metadata=dict(formatVersion=FORMAT_VERSION,appVersion=APP_VERSION,createdAt=datetime.now(timezone.utc).isoformat())
    config_data=json.dumps(config,ensure_ascii=False,indent=2).encode()
    if len(config_data)>MAX_CONFIG or sum(map(len,icons.values()))+len(config_data)>MAX_TOTAL or len(icons)+2>MAX_FILES:
        raise ValueError('Конфігурація перевищує ліміти переносного архіву.')
    output=destination(path,backend)
    fd,temporary=tempfile.mkstemp(dir=output.parent,prefix='.sidebar-backup-')
    try:
        with os.fdopen(fd,'w+b') as stream:
            with zipfile.ZipFile(stream,'w',compression=zipfile.ZIP_DEFLATED) as archive:
                archive.writestr('config.json',config_data)
                archive.writestr('metadata.json',json.dumps(metadata).encode())
                for name,data in icons.items(): archive.writestr(name,data)
            stream.flush();os.fsync(stream.fileno())
        if Path(temporary).stat().st_size>MAX_ARCHIVE: raise ValueError('Архів перевищує 64 MiB.')
        os.replace(temporary,output)
    finally:
        if os.path.exists(temporary): os.unlink(temporary)
    return dict(metadata=metadata,pages=len(config['pages']),icons=len(icons))


def apply(path,fingerprint,backend):
    config,metadata,icons,actual=read_archive(path,backend)
    if actual!=fingerprint: raise ValueError('Архів змінився після попереднього перегляду. Виберіть його знову.')
    current=backend.load();previous=(backend.ROOT/"config.json").read_bytes();notice=''
    if (backend.ROOT/'installed').exists():
        try: backend.check_conflicts(config)
        except (OSError,ValueError,RuntimeError,subprocess.SubprocessError) as error:
            config['behavior']['toggleKey']=current['behavior']['toggleKey']
            config['behavior']['settingsKey']=current['behavior']['settingsKey']
            config['behavior']['autostart']=current['behavior']['autostart']
            notice='Імпортовані клавіші не застосовано: конфлікт або перевірка недоступна. Залишено поточні робочі прив’язки.'
            print('archive keys retained: '+type(error).__name__,file=__import__('sys').stderr,flush=True)
    directory=backend.ROOT/'icons'
    if directory.is_symlink(): raise ValueError('Каталог іконок не може бути symlink.')
    created=[];directory_existed=directory.exists()
    # Every incoming icon has already passed hash/type/size checks. Hash assets are
    # immutable: existing files are never overwritten, rollback removes only ours.
    with tempfile.TemporaryDirectory(dir=backend.ROOT,prefix='.import-') as stage:
        staged=Path(stage)
        for name,data in icons.items():
            asset=staged/PurePosixPath(name).name
            fd=os.open(asset,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
            with os.fdopen(fd,'wb') as stream: stream.write(data);stream.flush();os.fsync(stream.fileno())
        try:
            if icons: directory.mkdir(exist_ok=True)
            for name,data in icons.items():
                target=backend.ROOT/name
                if target.exists() or target.is_symlink():
                    if target.is_symlink(): raise ValueError('Конфлікт збереженої іконки.')
                    existing=read_regular(target,MAX_ICON)
                    if existing!=data: raise ValueError('Конфлікт збереженої іконки.')
                else:
                    # Hard-link creation cannot overwrite a concurrently created asset.
                    os.link(staged/target.name,target);created.append(target)
            if icons:
                fd=os.open(directory,os.O_RDONLY|os.O_DIRECTORY)
                try: os.fsync(fd)
                finally: os.close(fd)
            backend.backup(backend.ROOT/'config.json')
            result=backend.handle(dict(action='save',config=config))
        except Exception:
            current_path=backend.ROOT/"config.json"
            if not current_path.exists() or current_path.read_bytes()!=previous: backend.atomic(current_path,previous.decode("utf-8"))
            for target in reversed(created): target.unlink(missing_ok=True)
            if not directory_existed and directory.exists():
                try: directory.rmdir()
                except OSError: pass
            raise
    result['action']='archive-import';result['notice']=notice;result['archive']=summary(config,metadata,icons,actual)
    return result
