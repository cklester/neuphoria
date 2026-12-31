# shorten.py FILE HOW OUT [SECONDS] : see readme.txt
import sys,os,re,shutil,concurrent.futures as cf,time,itertools
import setting
src,kind,out=sys.argv[1:4]; LIMIT=float(sys.argv[4]) if len(sys.argv)>4 else 100
J=setting.JOBS; t0=time.time(); no=itertools.count()
base=os.path.join('random-out','shorten-'+os.path.basename(out)); os.makedirs(base,exist_ok=True)
norm=lambda t:[b'ERR' if l.startswith(b'ERR') else l for l in t.replace(b'\r',b'').split(b'\n')]
def bad(lines):
    # is the translated program still wrong?
    d=os.path.join(base,'%d-%d'%(os.getpid(),next(no))); os.makedirs(d)
    try:
        with open(d+'/p.neu','wb') as f: f.write(b'without warning\n'+'\n'.join(lines).encode())
        a=setting.run(setting.NEU+['p.neu'],d,10,d+'/neu.txt')
        if kind.startswith('says:'): return kind[5:].encode() in open(d+'/neu.txt','rb').read()
        if a!=0: return False
        c=setting.run(setting.NEUC+['-o','p'+setting.EXE,'p.neu'],d,60,d+'/build.txt')
        if kind=='build': return c not in(0,'timeout')
        if c!=0: return False
        c=setting.run([os.path.abspath(d+'/p'+setting.EXE)],d,10,d+'/neuc.txt')
        if kind=='crash': return c not in(0,'timeout')
        return c==0 and norm(open(d+'/neu.txt','rb').read())!=norm(open(d+'/neuc.txt','rb').read())
    finally: shutil.rmtree(d,ignore_errors=True)
cur=[l for l in open(src,encoding='utf-8').read().split('\n') if l.strip() and l!='without warning']
if not bad(cur): print('the start is not wrong'); sys.exit(1)
ex=cf.ThreadPoolExecutor(J)
def units(ls):
    u=[]; i=0
    while i<len(ls):
        m=re.match(r'(function|procedure|record) (\w+)',ls[i]); j=i+1
        if m:
            while not ls[j-1].startswith('end '+m[1]): j+=1
            if j<len(ls) and ls[j]==m[2]+'()': j+=1
        u.append(ls[i:j]); i=j
    return u
flat=lambda u:[l for x in u for l in x]
def ddmin(items,test):
    n=max(1,len(items)//2)
    while time.time()-t0<LIMIT:
        i=0; changed=False
        while i<len(items) and time.time()-t0<LIMIT:
            st=[k for k in range(i,min(len(items),i+J*n),n)]
            good=[k for k,r in zip(st,ex.map(lambda k:test(items[:k]+items[k+n:]),st)) if r]
            if not good: i=st[-1]+n; continue
            changed=True
            allc=[x for j,x in enumerate(items) if not any(k<=j<k+n for k in good)]
            if len(good)>1 and test(allc): i=max(0,st[-1]+n-len(good)*n); items=allc
            else: items=items[:good[0]]+items[good[0]+n:]; i=good[0]
        if n==1 and not changed: break
        n=max(1,n//2)
    return items
def bodies(u):
    # only the last line of each routine, for as many of them as it goes on being wrong with
    can=[i for i,x in enumerate(u) if x[0].startswith('function') and len(x)>3]
    cut=lambda which:[x[:1]+x[-2:] if i in which else x for i,x in enumerate(u)]
    good=[i for i,r in zip(can,ex.map(lambda i:bad(flat(cut({i}))),can)) if r]
    while good and not bad(flat(cut(set(good)))): good=good[:len(good)//2]
    return cut(set(good))
u=units(cur); T=[x for x in u if x[0].startswith('procedure t')]; rest=[x for x in u if not x[0].startswith('procedure t')]
keep=ddmin(T,lambda t:bad(flat(rest+t))) if T else []
calls=''.join(flat(keep))
u=bodies(rest+keep)
# routines, from the last to the first, so that callers go before what they call
u=ddmin(u[::-1],lambda t:bad(flat(t[::-1])))[::-1]
u=bodies(u); u=ddmin(u[::-1],lambda t:bad(flat(t[::-1])))[::-1]
cur=flat(u); print('routines done',len(cur),round(time.time()-t0),flush=True)
def save(): open(out,'w',encoding='utf-8',newline='\n').write('\n'.join(cur)+'\n')
save()
ind=lambda l:len(l)-len(l.lstrip('\t'))
def blocks(ls):
    o=[]
    for i,l in enumerate(ls):
        m=re.match(r'\t+(if|for|while|switch|try)\b',l)
        if m and not re.search(r'\bend \w+$',l):
            for j in range(i+1,len(ls)):
                if ls[j]=='\t'*ind(l)+'end '+m[1]: break
            mid=[k for k in range(i+1,j) if ind(ls[k])==ind(l) and re.match(r'\t+(else|elsif|catch|finally)',ls[k])]
            o.append(ls[:i]+ls[j+1:])
            for a,b in zip([i]+mid,mid+[j]): o.append(ls[:i]+[x[1:] for x in ls[a+1:b]]+ls[j+1:])
            if len(mid) and m[1]!='try':
                for a,b in zip(mid,mid[1:]+[j]): o.append(ls[:a]+ls[b:])
        elif re.match(r'\t',l): o.append(ls[:i]+ls[i+1:])
    return o
def structure(cur):
    pos=0; since=0
    while time.time()-t0<LIMIT:
        c=blocks(cur); c.sort(key=len) if pos==0 else None
        if since>=len(c): break
        pos%=len(c); part=[c[(pos+k)%len(c)] for k in range(min(J,len(c)))]
        good=[x for x,r in zip(part,ex.map(bad,part)) if r]
        if good: cur=min(good,key=len); since=0; open(out,'w',encoding='utf-8',newline='\n').write('\n'.join(cur)+'\n')
        else: since+=J; pos+=J
    return cur
cur=structure(cur); save(); cur=ddmin(cur,bad); save()
shutil.rmtree(base,ignore_errors=True); print(out,len(cur),'lines',round(time.time()-t0),'s')
