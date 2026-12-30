# compare.py KIND FIRST COUNT [ROUTINES] : see readme.txt
import subprocess,sys,os,re,shutil,concurrent.futures as cf,time
import setting
kind,first,count=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
size=sys.argv[4] if len(sys.argv)>4 else {'programs':'40','operators':'300','library':'150'}[kind]

def split(p):
    # what each routine printed. After an error only the first line of its message is kept
    d={}; k='start'; order=[]
    for l in open(p,'rb').read().decode('utf-8','replace').replace('\r','').split('\n'):
        if re.match(r'f\d+ #\d+$',l): k=l; order.append(k); d[k]=[]
        elif not (d.get(k) and d[k][-1].startswith('ERR')): d.setdefault(k,[]).append(l)
        else: d[k][-1]+=' '+l
    return d,order
same=lambda v:['ERR' if l.startswith('ERR') else l for l in v]

def one(seed):
    d=os.path.join('random-out','%s-%d'%(kind,seed)); os.makedirs(d,exist_ok=True)
    with open(d+'/p.neu','wb') as f:
        subprocess.run([sys.executable,os.path.join(setting.HERE,kind+'.py'),str(seed),size],stdout=f,check=True)
    a=setting.run(setting.NEU+['p.neu'],d,40,d+'/neu.txt')
    if a=='timeout': return seed,'neu takes too long',[],d
    neu,order=split(d+'/neu.txt')
    if not order: return seed,'neu does not run it: '+open(d+'/neu.txt','rb').read(400).decode('utf-8','replace'),[],d
    c=setting.run(setting.NEUC+['-o','p'+setting.EXE,'p.neu'],d,120,d+'/build.txt')
    if c!=0: return seed,'neuc fails: '+open(d+'/build.txt','rb').read()[-300:].decode('utf-8','replace'),[],d
    b=setting.run([os.path.abspath(d+'/p'+setting.EXE)],d,40,d+'/neuc.txt')
    neuc,_=split(d+'/neuc.txt'); bad=[]
    for k in order:
        p,q=neu[k],neuc.get(k,['(nothing)'])
        if any(l.startswith('ERR') and 'type_check failure' in l for l in p): continue # neuc does not check own types
        if same(p)!=same(q): bad.append((k,' | '.join(p)[:300],' | '.join(q)[:300]))
    return seed,('exit codes %s and %s'%(a,b) if a!=b else ''),bad,d

t0=time.time(); wrong=0
with cf.ThreadPoolExecutor(setting.JOBS) as ex:
    for seed,note,bad,d in ex.map(one,range(first,first+count)):
        if note or bad:
            wrong+=1; print('%s %d: %s'%(kind,seed,note),flush=True)
            for k,p,q in bad[:5]: print('  %s\n    neu  %s\n    neuc %s'%(k,p,q),flush=True)
        else: shutil.rmtree(d,ignore_errors=True)
print('%d of %d programs differ, %d seconds'%(wrong,count,time.time()-t0))
sys.exit(wrong>0)
