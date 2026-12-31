# programs.py SEED [ROUTINES] : a random Neuphoria program that prints what its routines give
import random,sys
sys.stdout.reconfigure(encoding='utf-8',newline='\n')
seed=int(sys.argv[1]); NF=int(sys.argv[2]) if len(sys.argv)>2 else 25
R=random.Random(seed); r=R.random; ri=R.randint; ch=R.choice
MAXI=4611686018427387903
INTS=['0','1','2','3','-1','-2','5','7','10','100','255','256','-100','65536','1073741823','1073741824','-1073741824','2147483647','4294967296','9007199254740992',str(MAXI),str(MAXI-1),'-'+str(MAXI),'(-%d-1)'%MAXI]
FL=['0.5','1.5','-2.5','0.1','2.25','1e10','1e300','-1e-5','3.0','1e18','4.7e18','100.75']
STR=['""','"a"','"abc"','"hello"','"héy"','"xyz 12"','"aXb"','"€"']
KEYS=['"a"','"b"','"key"','1','2','2.5','{1,2}','"é"']
class F: pass
funcs=[]   # (name, param types, defaults from, return type)
class Gen:
    def __init__(s,ptypes):
        s.v={'I':[], 'A':[], 'S':[], 'T':[], 'O':[], 'M':[], 'L':[], 'P':[], 'Q':[], 'R':[], 'C':[]}; s.ro=set(); s.n=0; s.loop=0; s.trydepth=0; s.fin=0; s.lines=[]; s.ind=1; s.budget=ri(4,22); s.insw=0
        for i,t in enumerate(ptypes): s.v[t].append('p%d'%i)
    def out(s,x): s.lines.append('\t'*s.ind+x)
    def new(s): s.n+=1; return 'v%d'%s.n
    def small(s):  # an integer expression that is a small number
        c=ri(0,5)
        if c==0 and s.v['I']: return 'small(%s)'%ch(s.v['I'])
        if c==1: return 'length(%s)'%s.e(ch('ST'),1)
        if c==2 and s.v['S']: return 'length(%s)'%ch(s.v['S'])
        return str(ri(0,5))
    def e(s,t,d):
        g=getattr(s,'e'+t); return g(d)
    def var(s,t): return ch(s.v[t]) if s.v[t] else None
    def call(s,t,d):
        c=[f for f in funcs if f[3]==t]
        if not c or d<=0: return None
        f=ch(c[-12:]); a=[]
        n=len(f[1]); used=n
        if f[2]<n and r()<.6: used=ri(f[2],n)
        for i in range(used): a.append(s.e(f[1][i],d-1))
        if used<n and r()<.4:
            i=ri(used,n-1); a.append('p%d => %s'%(i,s.e(f[1][i],d-1)))
        return '%s(%s)'%(f[0],', '.join(a))
    def eI(s,d):
        v=s.var('I')
        if v and r()<.4: return v
        if d<=0 or r()<.15: return ch(INTS) if r()<.4 else str(ri(-3,9))
        c=ri(0,19)
        if c==17: return s.rcall('C',d)
        if c==18: a=s.eR(d-1); b=s.e(ch('RRCO'),d-1); return ch(['equal(%s, %s)','(%s == %s)','(%s != %s)','compare(%s, %s)','find(%s, {1, %s})'])%(a,b)
        if c==19: return ch(['routine(%s)','object(%s)','(object(%s) = 5)','atom(%s)','sequence(%s)','(object(%s) != 3)'])%s.e(ch('RCO'),d-1)
        if c==0: return 'length(%s)'%s.e(ch('STM'),d-1)
        if c==1: return 'find(%s, %s)'%(s.e('O',d-1),s.e('S',d-1))
        if c==2: return 'compare(%s, %s)'%(s.e('O',d-1),s.e('O',d-1))
        if c==3: return 'equal(%s, %s)'%(s.e('O',d-1),s.e('O',d-1))
        if c in(4,5): return '(%s %s %s)'%(s.e(ch('IA'),d-1),ch(['=','!=','<','>','<=','>=']),s.e(ch('IA'),d-1))
        if c in(6,7,8): return 'wrap(%s)'%s.e('A',d-1)
        if c==9: return '(%s %s %s)'%(s.eB(d-1),ch(['and','or','xor']),s.eB(d-1))
        if c==10: return '(not (%s))'%s.e(ch('IA'),d-1)
        if c==11: return '%s(%s)'%(ch(['integer','atom','sequence','string','object']),s.e('O',d-1))
        if c==12: return 'small(%s) %s %s'%(s.e('A',d-1),ch(['+','-','*']),ri(1,9)) if 0 else '(small(%s) %s %d)'%(s.e('A',d-1),ch(['+','-','*']),ri(1,9))
        if c==13: return 'floor(small(%s) / %d)'%(s.e('A',d-1),ch([2,3,4,8,-3]))
        if c==14: return s.call('I',d) or s.eI(d-1)
        if c==15: return 'match(%s, %s)'%(ch(['"a"','{1}','"xy"','"é"']),s.e(ch('ST'),d-1))
        return 'and_bits(small(%s), %d)'%(s.e('A',d-1),ri(1,255))
    def eB(s,d):
        if r()<.7: return '(%s %s %s)'%(s.e(ch('IA'),d-1),ch(['=','!=','<','>','<=','>=']),s.e(ch('IA'),d-1))
        return s.eI(d-1)
    def eA(s,d):
        v=s.var('A')
        if v and r()<.35: return v
        if d<=0 or r()<.15: return ch(FL) if r()<.5 else s.eI(0)
        c=ri(0,13)
        if c<=4: return '(%s %s %s)'%(s.e(ch('IAA'),d-1),ch(['+','-','*','+','-','*','/']),s.e(ch('IAA'),d-1))
        if c==5: return '-%s'%s.par(s.e(ch('IA'),d-1))
        if c==6: return 'floor(%s)'%s.e('A',d-1)
        if c==7: return 'remainder(%s, %s)'%(s.e(ch('IA'),d-1),ch(['3','7','-4','2.5','1000',s.e('I',d-1)]))
        if c==8: return 'floor(%s / %s)'%(s.e(ch('IA'),d-1),ch(['2','3','-2','16','0.5',s.e('I',d-1)]))
        if c==9: return '%s(%s, %s)'%(ch(['and_bits','or_bits','xor_bits']),s.e('I',d-1),s.e('I',d-1))
        if c==10: return s.call('A',d) or s.eA(d-1)
        if c==11: return 'power(small(%s), %d)'%(s.e('A',d-1),ri(0,5))
        if c==12: return ch(['not_bits(%s)','sqrt(small(%s) * 2)','cos(small(%s))'])%s.e('I',d-1)
        return s.eI(d)
    def par(s,x): return '('+x+')'
    def eT(s,d):
        v=s.var('T')
        if v and r()<.45: return v
        if d<=0 or r()<.3: return ch(STR)
        c=ri(0,7)
        if c==0: return '(%s & %s)'%(s.eT(d-1),s.eT(d-1))
        if c==1: return 'sprintf("%s", {%s})'%(ch(['%d','%x','<%d>']),'small(%s)'%s.e('A',d-1))
        if c==2: return '$"%s{%s}-{%s}"'%(ch(['','x ','é']),s.simple('IT'),s.simple('IT'))
        if c==3: return '(%s & %s)'%(s.eT(d-1),ch(["'c'","'é'","' '"]))
        if c==4: return 'repeat(%s, %s)'%(ch(["'z'","'€'"]),s.small())
        if c==5: return 'head(%s, %s)'%(s.eT(d-1),s.small())
        if c==6: return s.call('T',d) or s.eT(d-1)
        return 'tail(%s, %s)'%(s.eT(d-1),s.small())
    def simple(s,ts):
        c=[x for t in ts for x in s.v[t]]
        return ch(c) if c else str(ri(0,9))
    def eS(s,d):
        v=s.var('S')
        if v and r()<.45: return v
        if d<=0: return ch(['{}','{1, 2, 3}','{1.5, 2}','{{1}, "ab"}','"text"','{0, 0, 0, 0}','{1, 2.5, 3, 4, 5}'])
        c=ri(0,25)
        if c==22: return 'custom_sort(%s, %s)'%(s.eC(d-1),s.eS(d-1))
        if c==23: return 'filter(%s, %s)'%(s.eS(d-1),ch(['is_big',s.eR(d-1)]))
        if c==24: return 'apply(%s, %s)'%(s.eS(d-1),s.eR(d-1))
        if c==25: return '{%s}'%', '.join(s.e(ch('RRC'),d-1) for _ in range(ri(1,3)))
        if c<=3: return '{%s}'%', '.join(s.e(ch('IAOST'),d-1) for _ in range(ri(0,4)))
        if c==4: return 'append(%s, %s)'%(s.eS(d-1),s.e('O',d-1))
        if c==5: return 'prepend(%s, %s)'%(s.eS(d-1),s.e('O',d-1))
        if c in(6,7): return '(%s & %s)'%(s.eS(d-1),s.e(ch('SOIAT'),d-1))
        if c in(8,9):
            b=s.var('S') or s.par(s.eS(d-1))
            return '%s[%s..%s]'%(b,ch(['1','2',s.small()]),ch(['$','$-1','$',s.small()]))
        if c==10: return 'repeat(%s, %s)'%(s.e('O',d-1),s.small())
        if c==11: return 'remove(%s, %s)'%(s.eS(d-1),s.small()) if r()<.5 else 'remove(%s, %s, %s)'%(s.eS(d-1),s.small(),s.small())
        if c==12: return '%s(%s, %s, %s)'%(ch(['insert','splice']),s.eS(d-1),s.e('O',d-1),s.small())
        if c==13: return '%s(%s, %s)'%(ch(['head','tail']),s.eS(d-1),s.small())
        if c==14: return 'replace(%s, %s, %s, %s)'%(s.eS(d-1),s.e('O',d-1),s.small(),s.small())
        if c==15: return '(%s %s %s)'%(s.eS(d-1),ch(['+','-','*','=','<','>','and','or']),s.e('A',d-1))
        if c==16: x=s.eS(d-1); return '(%s %s %s)'%(x,ch(['+','-','*','=','!=']),x)
        if c==17: return '(%s %s %s)'%(s.eS(d-1),ch(['+','-','*','<=']),s.eS(d-1))
        if c==18: return '%s(%s)'%(ch(['-','not','floor']),s.eS(d-1))
        if c==19: return s.call('S',d) or s.eS(d-1)
        if c==20: return 'keys_of(%s)'%s.eM(d-1)
        return s.eT(d-1)
    def eL(s,d): # a sequence of integers only
        v=s.var('L')
        if v and r()<.6: return v
        if d<=0: return ch(['{1, 2, 3}','{0, 0, 0, 0}','{5, -1, 100, 7, 8, 9}'])
        c=ri(0,4)
        if c==0: return '{%s}'%', '.join(s.eI(d-1) for _ in range(ri(1,4)))
        if c==1: return 'append(%s, %s)'%(s.eL(d-1),s.eI(d-1))
        if c==2: return 'repeat(%s, %s)'%(s.eI(d-1),s.small())
        if c==3: return '(%s & %s)'%(s.eL(d-1),s.eL(d-1))
        return s.call('L',d) or s.eL(d-1)
    def eP(s,d):
        v=s.var('P')
        if v and r()<.6: return v
        if d<=0: return 'rec(name => "n")'
        a=[]
        if r()<.8: a.append('name => %s'%s.eT(d-1))
        else: a.append('name => "x"')
        if r()<.6: a.append('n => %s'%s.eI(d-1))
        if r()<.5: a.append('x => %s'%s.eA(d-1))
        if r()<.6: a.append('data => %s'%s.eS(d-1))
        if r()<.4: a.append('on => %s'%s.eR(d-1))
        R.shuffle(a); return 'rec(%s)'%', '.join(a)
    def eQ(s,d):
        v=s.var('Q')
        if v and r()<.6: return v
        if d<=0: return '{rec(name => "q")}'
        c=ri(0,3)
        if c==0: return 'append(%s, %s)'%(s.eQ(d-1),s.eP(d-1))
        if c==1: return '(%s & %s)'%(s.eQ(d-1),s.eQ(d-1))
        return '{%s}'%', '.join(s.eP(d-1) for _ in range(ri(1,3)))
    def eM(s,d):
        v=s.var('M')
        if v and r()<.6: return v
        if d<=0: return ch(['{=>}','{"a" => 1, 2 => {3}}'])
        if r()<.2: return s.call('M',d) or s.eM(d-1)
        return '{%s}'%(', '.join('%s => %s'%(k,s.e('O',d-1)) for k in R.sample(KEYS,ri(1,3))))
    def eO(s,d):
        v=s.var('O')
        if v and r()<.35: return v
        c=ri(0,19)
        if d>0:
            if c in(16,17): return s.rcall('O',d)
            if c==18: return s.eR(d-1)
            if c==19: return s.eC(d-1)
            if c<=2 and (s.v['S'] or s.v['L']): b=ch(s.v['S']+s.v['L']); return '%s[%s]'%(b,ch(['1','$','2',s.small()]))
            if c==3 and s.v['M']: return '%s[%s]'%(s.var('M'),ch(KEYS))
            if c==4: return s.call('O',d) or s.eI(d-1)
            if c==5 and s.v['S']: return '%s[%s][%s]'%(s.var('S'),s.small(),s.small())
            if c==6 and s.v['P']: return '%s.%s'%(s.var('P'),ch(['name','n','x','data','on']))
            if c==8 and s.v['Q']: return '%s[%s].%s'%(s.var('Q'),ch(['1','$',s.small()]),ch(['name','n','x','data','on']))
            if c==7: return 'id(%s)'%s.e(ch('IASTL'),d-1)
        return s.e(ch('IIAASTLMPQ' if d>0 else 'IAST'),d-1)
    # functions by name: R takes an object and gives one, C compares two objects
    def eR(s,d):
        v=s.var('R')
        if v and r()<.5: return v
        c=[f[0] for f in funcs if f[1]==['O'] and f[3]=='O']
        k=ri(0,5)
        if k<=2 and c: return ch(c[-12:])
        if k==3 and d>0: return 'pick(%s, %s, %s)'%(s.eR(d-1),s.eR(d-1),s.eI(d-1))
        if k==4 and s.v['P']: return '%s.on'%s.var('P')
        if k==5 and d>0: return '{%s, %s}[%s]'%(s.eR(d-1),s.eR(d-1),ch(['1','2','$']))
        return ch(['z1','z2','z3','id'])   # those at the end of the program, and one at its start
    def eC(s,d):
        v=s.var('C')
        if v and r()<.5: return v
        c=[f[0] for f in funcs if f[1]==['O','O'] and f[3]=='I']
        if c and r()<.6: return ch(c[-12:])
        return ch(['by_size','by_text','by_size'])
    def rcall(s,t,d):  # a call through a variable, or by call_func
        d=max(d,1)
        if t=='O':
            v=s.var('R')
            if v and '.' not in v and '[' not in v and r()<.8: return '%s(step(%s))'%(v,s.e('O',d-1))
            return 'call_func(%s, {step(%s)})'%(s.eR(d-1),s.e('O',d-1))
        v=s.var('C')
        if v and '.' not in v and r()<.8: return '%s(step(%s), %s)'%(v,s.e('O',d-1),s.e('O',d-1))
        return 'call_func(%s, {step(%s), %s})'%(s.eC(d-1),s.e('O',d-1),s.e('O',d-1))
    # statements
    def assignable(s,t): return [x for x in s.v[t] if x not in s.ro]
    def big(s,x):
        if s.loop or r()<.3: s.out('if too_big(%s) then'%x); s.ind+=1; s.out('%s = %s'%(x,'{=>}' if x in s.v['M'] else '""' if x in s.v['T'] else '{1, 2}')); s.ind-=1; s.out('end if')
    def stmt(s,d):
        s.budget-=1
        c=ri(0,41)
        if c<=5 or not any(s.assignable(t) for t in 'IASTOMLRC'):
            t=ch('IIAASSSTOOMLLPQRRC'); x=s.new(); decl={'I':'integer','A':'atom','S':'sequence','T':'string','O':'object','M':'map','L':'sequence','P':'rec','Q':'sequence of rec','R':'routine','C':'routine'}[t]
            if t=='S' and r()<.1: decl='object'
            s.out('%s %s = %s'%(decl,x,s.e(t,3))); s.scope.append((t,x)); s.v[t].append(x); return
        if c<=10:
            t=ch([t for t in 'IASTOMLPRC' if s.assignable(t)] ); x=ch(s.assignable(t))
            s.out('%s = %s'%(x,s.e(t,3)))
            if t in'STML': s.big(x)
            elif t=='O': s.out('if too_big(%s) then %s = 0 end if'%(x,x))
            return
        if c<=14:
            t=ch([t for t in 'IASTL' if s.assignable(t)] or ['']); 
            if not t: return s.pr()
            x=ch(s.assignable(t))
            if t=='I': s.out('%s = wrap(%s)'%(x,s.eA(2)) if r()<.4 else '%s = small(%s)\n%s%s %s %s'%(x,x,'\t'*s.ind,x,ch(['+=','-=','*=']),ri(1,9)))
            elif t=='A': s.out('%s %s %s'%(x,ch(['+=','-=','*=','/=']),s.e(ch('IA'),2)))
            elif t=='T': s.out('%s &= %s'%(x,s.eT(2))); s.big(x)
            elif t=='L': s.out('%s &= %s'%(x,s.e(ch('IL'),2))); s.big(x)
            else: s.out('%s %s %s'%(x,ch(['&=','&=','&=','+=','*=']),s.e(ch('OSTIA'),2))); s.big(x)
            return
        if c<=19:
            t=ch([t for t in 'SSLMPQQ' if s.assignable(t)] or ['']); 
            if not t: return s.pr()
            x=ch(s.assignable(t))
            if t=='M':
                k=ch(KEYS)
                s.out('%s[%s] %s %s'%(x,k,ch(['=','=','=','+=','&=']),s.e(ch('IAOS'),2)))
            elif t=='P':
                f=ch(['name','n','x','data','data','on']); 
                if f=='data' and r()<.5: s.out('%s.data[%s] = %s'%(x,s.small(),s.eO(2)))
                elif f=='data' and r()<.5: s.out('%s.data &= %s'%(x,s.eO(2)))
                else: s.out('%s.%s = %s'%(x,f,s.e({'name':'T','n':'I','x':'A','data':'S','on':'R'}[f],2)))
            elif t=='L': s.out('%s[%s] = %s'%(x,s.small(),s.eI(2)))
            elif t=='Q':
                i=ch(['1','$',s.small()]); k=ri(0,4)
                if k==0: s.out('%s[%s] = %s'%(x,i,s.eP(2)))
                elif k==1: s.out('%s[%s].n %s= %s'%(x,i,ch(['','+','-']),'small(%s)'%s.eI(2)))
                elif k==2: s.out('%s[%s].data[%s] = %s'%(x,i,s.small(),s.eO(2)))
                elif k==3: s.out('%s[%s].name &= %s'%(x,i,s.eT(1)))
                else: s.out('%s &= %s'%(x,s.eP(1)))
                s.out('if too_big(%s) then %s = {rec(name => "cut")} end if'%(x,x))
            else:
                k=ri(0,5); i=ch(['1','$',s.small()])
                if k<=1: s.out('%s[%s] = %s'%(x,i,s.eO(2)))
                elif k==2: s.out('%s[%s] %s %s'%(x,i,ch(['+=','-=','*=','&=']),s.e(ch('IAS'),2)))
                elif k==3: s.out('%s[%s..%s] = %s'%(x,s.small(),ch(['$',s.small()]),s.eO(2)))
                elif k==4: s.out('%s[%s][%s] = %s'%(x,i,s.small(),s.eO(2)))
                else: s.out('%s[%s] = append(%s, %s)'%(x,i,s.eS(1),s.eO(1)))
            if t in 'SM': s.big(x)
            return
        if d<=0: return s.pr()
        if c<=22:
            s.out('if %s then'%s.cond()); s.block(d-1)
            if r()<.35: s.out('elsif %s then'%s.cond()); s.block(d-1)
            if r()<.5: s.out('else'); s.block(d-1)
            s.out('end if'); return
        if c<=25:
            x=s.new(); k=ri(0,4)
            if k==0: s.out('for %s = %s to %s do'%(x,ri(-2,3),s.small())); s.loopb(d,[('I',x)])
            elif k==1: a=ri(1,9); s.out('for %s = %d to %d by -%d do'%(x,a,a-ri(0,8),ri(1,3))); s.loopb(d,[('I',x)])
            elif k==2: s.out('for %s in %s do'%(x,s.eS(2))); s.loopb(d,[('O',x)])
            elif k==3:
                y=s.new()
                if r()<.5: s.out('for %s, %s in %s do'%(y,x,s.e(ch('SL'),2))); s.loopb(d,[('O',x),('I',y)])
                else: s.out('for %s => %s in %s do'%(y,x,s.eM(2))); s.loopb(d,[('O',x),('O',y)])
            else: s.out('for %s = %s to %s by %s do'%(x,ch(FL[:5]),ri(1,4),ch(['0.5','0.75','1.5']))); s.loopb(d,[('A',x)])
            s.out('end for'); return
        if c==26:
            x=s.new(); s.out('integer %s = 0'%x); s.scope.append(('I',x)); s.v['I'].append(x); s.ro.add(x)
            s.out('while %s < %d and (%s) do'%(x,ri(1,6),s.cond()) if r()<.6 else 'while %s < %d do'%(x,ri(1,6))); s.ind+=1; s.out('%s += 1'%x); s.ind-=1; s.loopb(d,[]); s.out('end while'); return
        if c==27:
            t=ch('IOT'); s.out('switch %s do'%(('small(%s)'%s.eA(2)) if t=='I' else s.e(t,2)))
            pool=['0','1','2','3','4','10'] if t=='I' else ['"a"','"abc"','""','"héy"','"x"'] if t=='T' else ['0','1','"abc"','2','"a"','-1']
            R.shuffle(pool); s.insw+=1; s.ind+=1
            for _ in range(ri(1,3)):
                if not pool: break
                k=[pool.pop()]; 
                if r()<.3 and pool: k.append(pool.pop())
                s.out('case %s then'%', '.join(k)); s.block(d-1)
                if r()<.15 and pool: s.out('\tfallthru'); s.out('case %s then'%pool.pop()); s.block(d-1)
            if r()<.6: s.out('case else'); s.block(d-1)
            s.ind-=1; s.insw-=1; s.out('end switch'); return
        if c in(28,29):
            s.out('try'); s.trydepth+=1; s.block(d-1); s.trydepth-=1
            fin=r()<.25; x=s.new()
            if not fin or r()<.6: s.out('catch %s'%x); s.ind+=1; s.out('note("caught")'); s.ind-=1; s.block(d-1)
            if fin: s.out('finally'); s.fin+=1; l=s.loop; s.block(d-1); s.fin-=1
            s.out('end try'); return
        if c==30 and s.loop and not s.fin: s.out('if %s then %s end if'%(s.cond(),ch(['exit','continue']))); return
        if c==31 and not s.fin: s.out('if %s then'%s.cond()); s.ind+=1; s.out('return %s'%s.e(s.rt,2)); s.ind-=1; s.out('end if'); return
        if c==32:
            ts=[t for t in 'SOA' if len(s.assignable(t))>1]
            if ts: a,b=R.sample(s.assignable(ch(ts)),2); s.out('{%s, %s} = {%s, %s}'%(a,b,b,a)); return
        if c==33 and r()<.3: s.out('throw(%s)'%s.e(ch('TI'),1)); return
        if c==34:
            x=s.new(); y=s.new(); s.out('loop do'); s.ind+=1; s.out('steps += 1'); s.ind-=1; s.loopb(d,[]); s.out('until %s or steps > %d'%(s.cond(),ri(5,60))); s.out('end loop'); return
        if c==35 and s.assignable('S'):
            x=ch(s.assignable('S')); y=s.new(); s.out('for %s = 1 to length(%s) do'%(y,x)); s.ind+=1
            s.out(ch(['if %s > length(%s) then exit end if\n'%(y,x)+'\t'*s.ind+'%s[%s] = %s'%(x,y,s.eO(1)), 'if %s > length(%s) then exit end if\n'%(y,x)+'\t'*s.ind+'if atom(%s[%s]) then %s[%s] += %s end if'%(x,y,x,y,y)])); s.ind-=1; s.out('end for'); s.big(x); return
        if c==36 and s.v['I']:
            x=ch(s.v['I']); k=ch(['0','1','5','100','-1']); s.out('if %s %s %s then'%(x,ch(['>','<','=','!=','>=','<=']),k)); s.ind+=1; s.v['I'].append(x)
            s.out('note(%s)'%ch(['%s - %s','%s * 2 + %s','(%s = %s)','(%s < %s)','floor(%s / 2) + %s','remainder(%s, 7) - %s'])%(x,k)); s.ind-=1; s.v['I'].remove(x); s.block(d-1); s.out('end if'); return
        if c==37 and s.assignable('L'):
            x=ch(s.assignable('L')); s.out('%s[%s] %s= %s'%(x,ch(['1','$',s.small()]),ch('+-*'),'small(%s)'%s.eI(1))); s.big(x); return
        if c==38 and s.assignable('T'):
            x=ch(s.assignable('T')); s.out(ch(['%s[%s] = %s'%(x,s.small(),ch(["'Q'","'€'"])),'%s = insert(%s, %s, %s)'%(x,x,ch(["'Q'","'é'"]),s.small()),'%s = %s[%s..$]'%(x,x,ch(['1','2',s.small()])),'if length(%s) then %s[$] = \'z\' end if'%(x,x)])); return
        if c==39:
            k=ri(0,3)
            if k==0: s.out('%s = 0'%ch(s.assignable('R')) if s.assignable('R') and r()<.2 else 'call_proc(tell, {%s})'%s.e('O',1))
            elif k==1: x=s.new(); s.out('routine %s = tell'%x); s.out('%s(%s)'%(x,s.e('O',2)))
            elif k==2 and s.v['R'] and '.' not in s.v['R'][-1]: s.out('%s(step(%s))'%(s.v['R'][-1],s.e('O',1)))
            else: x=s.new(); s.out('map %s = {%s => %s, %s => 2}'%(x,s.eR(1),s.eO(1),s.eC(1))); s.out('note(%s)'%x); s.out('note(%s[%s])'%(x,s.eR(1)))
            return
        if c==40:
            x=s.new(); s.out('for %s in {%s} do'%(x,', '.join(s.eR(1) for _ in range(ri(1,3))))); s.loopb(d,[('R',x)]); s.out('end for'); return
        s.pr()
    def cond(s):
        k=ri(0,5)
        if k<=1: return s.eB(2)
        if k==2: return '%s and %s'%(s.eB(1),s.eB(2))
        if k==3: return '%s or %s'%(s.eB(1),s.eB(2))
        if k==4: return 'not (%s)'%s.eB(2)
        return s.eI(2)
    def pr(s): s.out('note(%s)'%s.e(ch('IASTOOMLPQRC'),2))
    def block(s,d):
        old=getattr(s,'scope',None); s.scope=[]; s.ind+=1
        for _ in range(ri(1,3)):
            if s.budget>0: s.stmt(d)
        if s.budget<=0 or r()<.1: s.pr()
        s.ind-=1
        for t,x in s.scope: s.v[t].remove(x)
        s.scope=old
    def loopb(s,d,vs):
        for t,x in vs: s.v[t].append(x); s.ro.add(x)
        s.loop+=1; s.block(d-1); s.loop-=1
        for t,x in vs: s.v[t].remove(x)
T={'I':'integer','A':'atom','S':'sequence','T':'string','O':'object','M':'map','L':'sequence','P':'rec','Q':'sequence of rec','R':'routine','C':'routine'}
print('''without warning
include std/sort.e
include std/sequence.e
record rec
	string name
	integer n = 3
	atom x = 1.5
	sequence data = {1, 2}
	routine on = z1
end record
integer steps = 0, lines = 0
function wrap(object x)
	if integer(x) then
		return x
	end if
	return 11
end function
function small(object x)
	if integer(x) and x >= -20 and x <= 20 then
		return x
	elsif integer(x) then
		return remainder(x, 20)
	end if
	return 4
end function
function id(object x)
	return x
end function
function count(object x, integer deep = 0)
	if atom(x) or object(x) = 5 or deep > 9 then
		return 1
	end if
	integer n = 1
	if map(x) then
		for k => v in x do
			n += 1 + count(v, deep + 1)
		end for
		return n
	end if
	if length(x) > 200 then
		return 1000
	end if
	for i = 1 to length(x) do
		n += count(x[i], deep + 1)
		if n > 400 then
			exit
		end if
	end for
	return n
end function
function too_big(object x)
	steps += 1
	if steps > 3000 then
		throw("steps")
	end if
	return count(x) > 150
end function
function keys_of(object m)
	sequence s = {}
	for k => v in m do
		s = append(s, k)
	end for
	return s
end function
function show(object x)
	if integer(x) then
		return sprintf("%d", x)
	elsif atom(x) then
		return sprintf("%.14g", x) & "f"
	elsif object(x) = 5 then
		return sprintf("<%v>", {x})
	elsif map(x) then
		sequence s = "<"
		for k => v in x do
			s &= show(k) & "=>" & show(v) & " "
		end for
		return s & ">"
	elsif string(x) then
		return '"' & x & '"'
	end if
	sequence s = "{"
	for i = 1 to length(x) do
		s &= show(x[i]) & ","
		if length(s) > 3000 then
			return s & "..."
		end if
	end for
	return s & "}"
end function
procedure note(object x)
	steps += 1
	if steps > 3000 then
		throw("steps")
	end if
	puts(1, "  " & show(x) & "\\n")
end procedure
function step(object x)
	steps += 1
	if steps > 3000 then
		throw("steps")
	end if
	return x
end function
function pick(routine a, routine b, integer n)
	if n > 2 then
		return a
	end if
	return b
end function
integer g_i = 5
atom g_a = 2.5
constant C_I = 12, C_T = "cönst", C_S = {1, "two", {3.5}}, C_A = 0.25
sequence g_l = {4, 5, 6}
sequence of rec g_r = {rec(name => "one"), rec(name => "two", n => 5)}
rec g_p = rec(name => "glob")
sequence g_s = {1, {2, 3}, "four"}
object g_o = "obj"
map g_m = {"a" => 1}
routine g_f = z2, g_c = by_size
constant C_F = z3
''')
main=[]
for i in range(NF):
    pt=[ch('IASTOMLPQRRC') for _ in range(ri(0,4))]; rt=ch('IASTOMLR')
    if r()<.3: pt,rt=ch([(['O'],'O'),(['O'],'O'),(['O','O'],'I')])
    g=Gen(pt); g.rt=rt
    for t,x in (('I','g_i'),('A','g_a'),('S','g_s'),('O','g_o'),('M','g_m'),('L','g_l'),('P','g_p'),('Q','g_r'),('P','g_r[1]'),('I','C_I'),('T','C_T'),('S','C_S'),('A','C_A'),('R','g_f'),('C','g_c'),('R','C_F')):
        if r()<.3: g.v[t].append(x); (g.ro.add(x) if x[0]=='C' else 0)
    if r()<.2: g.budget=1
    nd=len(pt); ds=[None]*len(pt)
    if pt and not (rt in 'OI' and pt in(['O'],['O','O'])) and r()<.4:
        nd=ri(0,len(pt)-1)
        for k in range(nd,len(pt)):
            h=Gen(pt[:k]); ds[k]=h.e(pt[k],1)
    g.scope=[]
    small=r()<.25
    if not small:
        while g.budget>0: g.stmt(3)
    ret=g.e(rt,3)
    ps=', '.join('%s p%d%s'%(T[t],k,'' if ds[k] is None else ' = '+ds[k]) for k,t in enumerate(pt))
    print('function f%d(%s)'%(i,ps)); print('\n'.join(g.lines)); print('\treturn %s\nend function\n'%ret)
    funcs.append(('f%d'%i,pt,nd,rt))
    for _ in range(3):
        h=Gen([]); a=[h.e(t,2) for t in pt]
        main.append(('f%d'%i,a))
for k,(f,a) in enumerate(main):
    how=r()
    call='%s(%s)'%(f,', '.join(a)) if how<.75 else 'call_func(%s, {%s})'%(f,', '.join(a)) if how<.9 else 'call_func(routine_id("%s"), {%s})'%(f,', '.join(a))
    print('procedure t%d()\n\tputs(1, "%s #%d\\n")\n\tsteps = 0\n\ttry\n\t\tnote(%s)\n\tcatch e\n\t\tputs(1, "ERR " & e.message & "\\n")\n\tend try\nend procedure\nt%d()'%(k,f,k,call,k))
print('steps = 0\nnote({g_i, g_a, g_s, g_o, g_m})')
print("""
function z1(object x)
	return {x, 1}
end function
function z2(object x)
	if atom(x) then
		return -x
	end if
	return x
end function
function z3(object x)
	return g_i
end function
function is_big(object x)
	return compare(x, 3) > 0
end function
function by_size(object a, object b)
	return compare(count(a), count(b))
end function
function by_text(object a, object b)
	return -compare(show(a), show(b))
end function
procedure tell(object x)
	note({"told", x})
end procedure
""")
