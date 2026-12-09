"""Compile reviewed reference derivatives; no gear database ships in the addon."""
from pathlib import Path
import argparse,json,re
ROOT=Path(__file__).resolve().parents[1]

def build():
    data=json.loads((ROOT/'Development/Fixtures/advice_reference.json').read_text(encoding='utf-8'))
    rows=[]
    for profile in ['MM','ENH','ASSA']:
        values=data['references'][profile]
        fields=','.join(f'{key}={value:g}' for key,value in values.items())
        rows.append(f'    {profile}={{{fields}}},')
    return 'local references={\n'+'\n'.join(rows)+'\n}'

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args()
    path=ROOT/'Source/ElvUI_GearLens/AdviceValuation.lua';text=path.read_text(encoding='utf-8')
    match=re.search(r'local references=\{\n.*?\n\}',text,re.S)
    if not match:raise ValueError('Missing reference block')
    block=build()
    if args.check:
        if match[0]!=block:raise ValueError('Stale advice reference data')
    else:path.write_text(text[:match.start()]+block+text[match.end():],encoding='utf-8',newline='\n')
    print('Advice reference data is current')
