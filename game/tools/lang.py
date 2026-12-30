#!/usr/bin/env python3
"""Texts of the game that a language doesn't have yet.   lang.py [es] [--since origin/main | --all]
Reads the texts out of the scripts and the data as the game writes them ({} for whatever is put in) and compares them with
data/lang/<code>.json. Without --all it shows only what is new since the given version. Names of places, ships and people
that shall stay go into "keep". Texts put together in ways this can't see show up with GLOBE_WORDS=<file> while playing.
How languages work: CONTRACTS.md section 14."""
import collections,glob,json,os,re,subprocess,sys,tempfile
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..'))
skip=re.compile(r'(_test|test|_sheet|botcrowd|/film|lint|selftest|photos|meter|report)\.gd$|/bots/')
tok=re.compile(r'''(?P<c>\#[^\n]*)|(?P<s>[&^$]?"""(?:.|\n)*?"""|[&^$]?"(?:\\.|[^"\\])*"|[&^$]?'(?:\\.|[^'\\])*')|(?P<n>\n)|(?P<w>[ \t]+)|(?P<i>[A-Za-z_0-9.@$]+)|(?P<o>.)''')
def unesc(s):
    return s.replace('\\n','\n').replace('\\t','\t').replace('\\"','"').replace("\\'","'").replace('\\\\','\\')
OPEN='([{';CL=')]}'
def parse(src):
    toks=[]
    line=1
    for m in tok.finditer(src):
        k=m.lastgroup;v=m.group()
        if k in 'cw':
            pass
        elif k=='n': toks.append(('n','\n',line))
        else: toks.append((k,v,line))
        line+=v.count('\n')
    return toks
SEP={',',';',':','=','?','<','>','!','&','|','{','[','('}
KW={'if','else','and','or','not','in','return','var','const','elif','while','for','match','await','is','as'}
def chains(toks):
    out=[]
    # recursive: process sequence at a depth
    def run(i,close):
        cur=[] ; ops=[]  # cur operand tokens
        def endop():
            nonlocal cur
            ops.append(cur);cur=[]
        def flush():
            nonlocal ops
            endop()
            emit(ops);ops=[]
        while i<len(toks):
            k,v,l=toks[i]
            if k=='o' and v in OPEN:
                j=run(i+1,CL[OPEN.index(v)])
                cur.append(('g',v,l));i=j;continue
            if k=='o' and v in CL:
                flush();return i+1
            if k=='n':
                if close is None: flush()
                elif toks[i-1][1] not in '+%' : pass
                i+=1;continue
            if k=='o' and v=='+':
                if i+1<len(toks) and toks[i+1][1]=='=': flush();i+=2;continue
                endop();i+=1;continue
            if (k=='o' and v in ',;:=?<>!&|') or (k=='i' and v in KW): flush();i+=1;continue
            cur.append((k,v,l));i+=1
        flush();return i
    def emit(ops):
        if not any(t[0]=='s' for o in ops for t in o): return
        r='';line=0;has=False
        for o in ops:
            if o and o[0][0]=='s' and o[0][1][0] not in '&^$':
                line=line or o[0][2]
                q=o[0][1]; s=q[3:-3] if q.startswith('"""') else q[1:-1]
                s=unesc(s)
                if any(t[1]=='%' for t in o[1:2]): s=re.sub(r'%[-+0-9.]*[sdf]','{}',s).replace('%%','%')
                s=re.sub(r'\{[a-z_0-9]+\}','{}',s) if len(o)>1 and o[1][1].startswith('.format') else s
                r+=s
            else:
                r+='{}' if o else ''
        out.append((line,r))
    i=0
    while i<len(toks): i=run(i,None)
    return out
def human(s):
    t=re.sub(r'\[/?[a-z_]+[^\]]*\]|\{\}','',s)
    if not re.search('[A-Za-z]{2}',t): return False
    if re.match(r'^(res|user|https?)://|^/|^--|^[#@]',s): return False
    if re.fullmatch(r'\s*[a-z0-9_./:#*]+\s*',t): return False   # ids
    if re.search(r'[a-z]_[a-z]',t) and ' ' not in t.strip(): return False
    if not re.search(r'[A-Z]|[a-z] |  | [a-z]',t): return False
    return True

gap=lambda t: re.sub(r'%[-+0-9.]*[sdf]|\{[a-z_0-9]+\}','{}',t) # named gaps and constants filled in elsewhere
def walk(o,out,where):
    if isinstance(o,dict):
        for v in o.values(): walk(v,out,where)
    elif isinstance(o,list):
        for v in o: walk(v,out,where)
    elif isinstance(o,str) and human(o): out.setdefault(gap(o),where)
def texts(root):
    out=collections.OrderedDict(); p=os.path.join(root,'game/project/')
    for f in sorted(glob.glob(p+'scripts/**/*.gd',recursive=True)):
        if skip.search(f): continue
        for l,s in chains(parse(open(f,encoding='utf8').read())):
            if human(s): out.setdefault(gap(s),'%s:%d'%(f[len(p):],l))
    for f in sorted(glob.glob(p+'data/**/*.json',recursive=True)):
        if '/lang/' not in f: walk(json.load(open(f,encoding='utf8')),out,f[len(p):])
    return out
def before(ref):
    with tempfile.TemporaryDirectory() as d:
        tar=subprocess.run(['git','-C',ROOT,'archive',ref,'game/project/scripts','game/project/data'],check=True,capture_output=True).stdout
        subprocess.run(['tar','-x','-C',d],input=tar,check=True)
        return texts(d)
if __name__=='__main__':
    a=sys.argv[1:]; code=next((x for x in a if re.fullmatch('[a-z]{2}',x)),'es')
    book=json.load(open(os.path.join(ROOT,'game/project/data/lang/%s.json'%code),encoding='utf8'))
    have={k.strip().lower() for k in list(book['words'])+book['keep']}
    old={} if '--all' in a else before(a[a.index('--since')+1] if '--since' in a else 'origin/main')
    new=[(t,w) for t,w in texts(ROOT).items() if t not in old and t.strip().lower() not in have]
    for t,w in new: print('%s\t%s'%(w,t.replace('\n','\\n')))
    print('%d texts without %s'%(len(new),code),file=sys.stderr)
