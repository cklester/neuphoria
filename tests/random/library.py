# library.py SEED N : random calls of the library's routines, with their signatures read from the source
import random,sys,re,os
sys.stdout.reconfigure(encoding='utf-8',newline='\n')
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); r=R.random; ch=R.choice
I=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','include')
MODS='sequence text math search convert sort stats base64 types seqops utils map regex get datetime json serialize wildcard unicode flags scinot primes stack hash'.split()
NO='merge|error_message|crash|get_ovector|shuffle|rand|now|now_gmt|parse|date|new_from_file|load|peek|poke|get|read|write|dump|gets|task|set_encoding|sample|pick|save|deserialize|option_spec|from_unix|routine|get_bytes|get_dstring|get_encoding|days_in_year|value'
sigs=[]
for m in MODS:
    try: t=open('%s/std/%s.e'%(I,m),encoding='utf-8',errors='replace').read()
    except OSError: continue
    for f,p in re.findall(r'^public (?:override )?function (\w+)\s*\(((?:[^()"]|"(?:[^"\\]|\\.)*"|\([^()]*\))*)\)',t,re.M):
        if re.search(NO,f) or (m,f)==('datetime','new'): continue
        if m in('map','stack') and re.match('new|copy',f): continue # the number of a new map means nothing
        d=0;q='';ps=[];
        for c in p+',':
            if c==',' and d==0: ps.append(q.strip()); q=''; continue
            d+= (c in '({')-(c in ')}'); q+=c
        ps=[x for x in ps if x]
        if any(x.count('"')%2 for x in ps): continue
        sigs.append((m,f,[(x.split()[0],'=' in x) for x in ps]))
V={'integer':['0','1','2','3','-1','5','8','-3','100','65536','4611686018427387903'],
'atom':['0','1','2.5','-1','0.1','1e10','7','-2.5','100','1e300','4294967296'],
'string':['""','"a"','"abc"','"hello world"','"héllo"','"a,b,,c"','"  trim "','"123"','"-1.5e3"','"x=1; y=2"','"ABC"','"€uro"'],
'sequence':['{}','{1, 2, 3}','{3, 1, 2, 2}','{1.5, 2, -1}','{"a", "bb", "abc"}','{{1, "a"}, {2, "b"}}','"abc"','"hello world"','{0, {1, {2, "x"}}}','{"b", 1, 2.5}','repeat(7, 5)','{{1, 2}, {3, 4}}','"a,b,,c"','""'],
'map':['map:new()','map:new_from_kvpairs({{"a", 1}, {2, 3}})'],'stack':['stack:new()'],'num':['{=>}'],
'regex':['regex:new("[a-c]+")','regex:new("(\\\\w)(\\\\d*)")'],
'datetime':['datetime:new(2024, 2, 29, 12, 30, 1.5)','datetime:new(1999, 12, 31)']}
def val(t,d=0):
    if t=='routine' or t in('object','sequence') and r()<.06: return ch(['one','two','small','{one, 2}'] if t!='routine' else ['one','two','small'])
    if t=='boolean': return ch(['0','1'])
    if t in('map','stack','regex','datetime') or t in V and r()<.95: return ch(V.get(t,V['map']))
    if t in('sequence','object','string') and d<1 and r()<.15:
        return call(ch(sigs),d+1)
    return ch(V[ch(['integer','atom','string','sequence','sequence','map' if r()<.2 else 'string'])])
def call(s,d=0):
    m,f,ps=s; a=[]
    for t,df in ps:
        if df and r()<.45: break
        a.append(val(t,d))
    return '%s:%s(%s)'%('m_'+m if 0 else m,f,', '.join(a))
print('without warning')
for m in MODS: print('include std/%s.e as %s'%(m,m))
print('''function one(object x)
	return {x, 1}
end function
function two(object a, object b)
	return compare(b, a)
end function
function small(object x)
	return compare(x, 3) < 0
end function
function show(object x, integer deep = 0)
	if integer(x) then
		return sprintf("%d", x)
	elsif atom(x) then
		return sprintf("%.13g", x) & "f"
	elsif object(x) = 5 then
		return sprintf("<%v>", {x})
	elsif string(x) then
		return '"' & x & '"'
	elsif map(x) then
		sequence s = "<"
		for k => v in x do
			s &= show(k) & "=>" & show(v) & " "
		end for
		return s & ">"
	end if
	sequence s = "{"
	for i = 1 to length(x) do
		s &= show(x[i], deep + 1) & ","
		if length(s) > 2000 then
			return s & "..."
		end if
	end for
	return s & "}"
end function
''')
for k in range(N):
    s=ch(sigs)
    print('procedure t%d()\n\tputs(1, "f%d #0\\n")\n\ttry\n\t\tputs(1, "  " & show(%s) & "\\n")\n\tcatch e\n\t\tputs(1, "ERR " & e.message & "\\n")\n\tend try\nend procedure\nt%d()'%(k,k,call(s),k))
