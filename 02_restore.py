"""Local file verification and optional restoration, Python 3.9+. No network or live editor access."""
from pathlib import Path
import argparse,hashlib,json,os,shutil,subprocess,sys,csv
root=Path(__file__).resolve().parent
def digest(f):
    return hashlib.sha256(f.read_bytes()).hexdigest()
def fail(msg):raise SystemExit('STOP: '+str(msg))
def verify():
    with (root/'01_FILES.tsv').open('r',encoding='utf-8-sig',newline='') as fp:
        rows=list(csv.DictReader(fp,delimiter='\t'))
    paths=set()
    files=set()
    for item in rows:
        name=item['file']
        rel=item['restore_as']
        for value in (name,rel):
            if not value or ':' in value or '\\' in value or value.startswith('/') or any(t in ('','.','..') for t in value.split('/')):fail(value)
        if '/' in name or name.casefold() in files or rel.casefold() in paths:fail(name)
        f=root/name
        if not f.is_file() or f.is_symlink() or f.stat().st_size!=int(item['bytes']) or digest(f)!=item['sha256']:fail('missing or modified '+name)
        files.add(name.casefold())
        paths.add(rel.casefold())
    if len(rows)!=4353 or sum(i['restore_as'].startswith('Import/') for i in rows)!=4156:fail('incomplete file index')
    print('Verified',len(rows),'files',flush=True)
    return rows
def node():
    n=shutil.which('node')
    if not n:fail('Node.js is only required for building from source and simulating')
    return n
def run(game,*argv,report=False):
    env=os.environ.copy()
    for key in ['COAST_PROJECT','NODE_PATH','NODE_OPTIONS']:env.pop(key,None)
    return subprocess.run([node(),*argv],cwd=game,env=env,check=True,stdout=subprocess.PIPE if report else None).stdout
def compare(rows,folder):
    expected={i['restore_as'][7:]:i['sha256'] for i in rows if i['restore_as'].startswith('Import/')}
    built={f.relative_to(folder).as_posix():digest(f) for f in folder.rglob('*') if f.is_file()}
    bad=[n for n in expected.keys()|built.keys() if built.get(n)!=expected.get(n)]
    if bad:fail('Import mismatch: '+str(sorted(bad)[:8]))
    print('Import matches all',len(built),'files',flush=True)
def emit(rows,dest,source):
    if dest.exists() or root in dest.parents:fail('Choose a new directory outside the flat backup.')
    if source:node()
    dest.mkdir(parents=True)
    for item in rows:
        key=item['restore_as']
        if source and key.startswith('Source/'):rel=key[7:]
        elif source and key.startswith('Import/sandbox/assets/') and key.endswith(('.png','.ogg')):
            rel='Coast2D/'+key[len('Import/sandbox/assets/'):]
        elif not source and key.startswith('Import/'):rel=key[7:]
        else:continue
        out=dest/rel
        if dest not in out.resolve().parents or out.exists():fail(rel)
        out.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(root/item['file'],out)
    if source:
        run(dest/'Coast2D','build.cjs')
        compare(rows,dest/'Coast2D/Import')
    else:compare(rows,dest)
def test(rows,dest,levels):
    game=dest/'Coast2D'
    compare(rows,game/'Import')
    for lv in levels:
        data=run(game,'--max-old-space-size=512','mcp/simulate.mjs','149',str(lv),'1234',report=True)
        result=json.loads(data.decode('utf-8'))
        ref=json.loads((root/('Check_'+str(lv)+'.json')).read_text(encoding='utf-8'))
        for key in ['monsterEncounters','level','snapshot','summary','gameSeconds','presentationSeconds','casts','frames1x','frames2x','images','sounds','checks','exportMatch']:
            if result[key]!=ref[key]:fail('test mismatch '+str(lv)+' '+key)
        print('PASS',lv,'time',result['gameSeconds'],'casts',result['casts'],'checks',len(result['checks']),flush=True)
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('action',nargs='?',choices=['verify','export','build','test','test-all'],default='verify')
    ap.add_argument('work',nargs='?',type=Path)
    args=ap.parse_args()
    if args.action!='verify' and not args.work:ap.error('supply a work directory')
    rows=verify()
    if args.action=='verify':return
    dest=args.work.resolve()
    if args.action in ('export','build'):emit(rows,dest,args.action=='build')
    else:test(rows,dest,[1] if args.action=='test' else [1,100,10000,100000])
if __name__=='__main__':main()

