"""Optional presentation assets; independent of application icons and coordinates."""
import math
import re

STATES=('running','hovered','selected','center')
RANGES={'scale':(0.25,3),'opacity':(0,1),'offsetX':(-256,256),'offsetY':(-256,256),
        'rotation':(-360,360),'spinSpeed':(-360,360)}

def validate(value):
    if not isinstance(value,dict) or value.keys()-{'enabled',*STATES}: raise ValueError('Некоректне декоративне оформлення.')
    if 'enabled' in value and type(value['enabled']) is not bool: raise ValueError('Invalid decoration enabled')
    for state in STATES:
        if state not in value:continue
        entry=value[state]
        if not isinstance(entry,dict) or entry.keys()-{'image','colorMode','spin',*RANGES}: raise ValueError('Invalid decoration state')
        ref=entry.get('image','')
        if not isinstance(ref,str) or '\0' in ref or len(ref)>8192:raise ValueError('Invalid decoration image')
        if ref and not (re.fullmatch(r'icons/[0-9a-f]{64}\.(png|svg)',ref) or (ref.startswith(('/','~/','file:')) and re.search(r'\.(png|svg)$',ref,re.IGNORECASE))):
            raise ValueError('Декоративний фон: виберіть локальний PNG або SVG.')
        if entry.get('colorMode','original') not in ('original','accent'):raise ValueError('Invalid decoration color mode')
        if type(entry.get('spin',False)) is not bool:raise ValueError('Invalid decoration spin')
        for key,(low,high) in RANGES.items():
            number=entry.get(key,1 if key in ('scale','opacity') else 30 if key=='spinSpeed' else 0)
            if type(number) not in (int,float) or not math.isfinite(number) or not low<=number<=high:raise ValueError('Invalid decoration '+key)

def asset_refs(config):
    owners=[config['appearance']]+[p['appearance'] for p in config.get('stylePresets',[])]+[item for page in config['pages'] for item in page['items']]
    for owner in owners:
        for state in STATES:
            entry=owner.get('decorations',{}).get(state,{})
            if entry.get('image'):yield entry,'image'
