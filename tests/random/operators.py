# operators.py SEED N : each operator with each kind of operand, at the edges
import random,sys
sys.stdout.reconfigure(encoding='utf-8',newline='\n')
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); r=R.random; ch=R.choice
INTS=['0','1','2','3','-1','-2','5','-7','10','16','255','-128','32767','32768','65535','65536','-65536','1073741823','1073741824','-1073741824','2147483647','2147483648','-2147483648','4294967295','4294967296','134217729','3037000499','9007199254740992','9007199254740993','2305843009213693952','4611686018427387903','4611686018427387902','-4611686018427387903','(-4611686018427387903-1)']
FL=['0.5','-0.5','1.5','2.0','-3.0','0.1','1e10','1e18','4.7e18','-4.7e18','1e300','1e-300','4611686018427387904.0','9007199254740993.0','2.5','-1e-5','1e308']
SEQ=['{1, 2, 3}','{0, -1, 1.5}','"abc"','"héy"','""','{}','{4611686018427387903, 2, -1}','{{1, 2}, 0, "a"}','{0.5, 1.5, 2.5}','repeat(3, 20)','repeat(2.5, 20)']
ROU=['id','show','note','other']
BIN=['+','-','*','/','=','!=','<','>','<=','>=','and','or','xor','+','-','*','/']
FN2=['and_bits','or_bits','xor_bits','remainder','power','compare','equal']
FN1=['not ','-','floor','sqrt','not_bits','integer','atom','sequence','object','string','length']
print('''without warning
include std/math.e
function show(object x)
	if integer(x) then
		return sprintf("%d", x)
	elsif atom(x) then
		return sprintf("%.15g", x) & "f"
	elsif object(x) = 5 then
		return sprintf("<%v>", {x})
	elsif string(x) then
		return '"' & x & '"'
	end if
	sequence s = "{"
	for i = 1 to length(x) do
		s &= show(x[i]) & ","
	end for
	return s & "}"
end function
procedure note(object x)
	puts(1, "  " & show(x) & "\\n")
end procedure
function id(object x)
	return x
end function
function other(object x, object y)
	return y
end function
''')
K={'I':['const','integer','atom','object','gint','call','elem'],'A':['const','atom','object','gatom','call','elem'],'S':['const','sequence','object','call','elem'],'R':['const','routine','object','call','elem']}
gi=0
for k in range(N):
    pre=[]; dec=[]; par=[]; arg=[]
    n=[0]
    def operand():
        t=ch('IIIIIAAAS' if seqs else 'IIIIIAAA')
        if rous and r()<.3: t='R'
        v=ch({'I':INTS,'A':FL,'S':SEQ,'R':ROU}[t]); kind=ch(K[t]); n[0]+=1; x='x%d'%n[0]
        if kind=='const': return v,t
        if kind=='call': return 'id(%s)'%v,t
        if kind=='elem': dec.append('\tsequence %s = {%s, 0}'%(x,v)); return x+'[1]',t
        if kind in('gint','gatom'):
            pre.append('%s g%d_%s = %s'%({'gint':'integer','gatom':'atom'}[kind],k,x,v)); return 'g%d_%s'%(k,x),t
        if r()<.5: par.append('%s %s'%(kind,x)); arg.append(v)
        else: dec.append('\t%s %s = %s'%(kind,x,v))
        return x,t
    seqs=r()<.25; rous=r()<.15
    def expr(d):
        if d==0: return operand()[0]
        c=r()
        if c<.6: return '(%s %s %s)'%(expr(d-1 if r()<.4 else 0),ch(BIN),expr(d-1 if r()<.4 else 0))
        if c<.7:return 'floor(%s / %s)'%(expr(0),expr(0))
        if c<.85: return '%s(%s, %s)'%(ch(FN2),expr(d-1),expr(0))
        return '%s(%s)'%(ch(FN1),expr(d-1))
    if rous: BIN+=['==','!=','&']
    e=expr(ch([1,1,2,3])); how=ch(['ret','ret','int','if','opeq','while','andif','slot','for','atom','mix'])
    if rous: del BIN[-3:]
    if e in SEQ and how in('int','atom'): e='id(%s)'%e # (else neu does not run the program)
    b=[]
    if how=='ret': b=['\treturn '+e]
    elif how=='int': b=['\tinteger y = '+e,'\treturn y']
    elif how=='atom': b=['\tatom y = '+e,'\ty += 1','\treturn {y, integer(y)}']
    elif how=='if': b=['\tif %s then'%e,'\t\treturn "yes"','\telse','\t\treturn "no"','\tend if']
    elif how=='andif': b=['\tif %s %s %s then'%(e,ch(['and','or']),expr(1)),'\t\treturn "yes"','\tend if','\treturn "no"']
    elif how=='opeq': b=['\t%s y = %s'%(ch(['object','object','atom','integer']),operand()[0]),'\ty %s= %s'%(ch('+-*/'),e),'\treturn y']
    elif how=='while': b=['\tinteger y = 0','\twhile %s do'%e,'\t\ty += 1','\t\tif y > 3 then','\t\t\texit','\t\tend if','\tend while','\treturn y']
    elif how=='slot': b=['\tsequence y = repeat(0, 3)','\ty[2] = %s'%e,'\ty[2] %s= %s'%(ch('+-*'),operand()[0]),'\treturn y']
    elif how=='for': b=['\tatom y = 0','\tfor i = 1 to 3 do','\t\ty += i * %s'%operand()[0],'\t\tif y > %s then'%operand()[0],'\t\t\ty -= %s'%operand()[0],'\t\tend if','\tend for','\treturn {y, %s}'%e]
    else: x,_=operand(); b=['\tobject y = %s'%x,'\tif integer(y) then','\t\treturn y %s %s'%(ch(BIN),operand()[0]),'\tend if','\treturn %s'%e]
    print('\n'.join(pre)); print('function f%d(%s)'%(k,', '.join(par))); print('\n'.join(dec+b)); print('end function')
    print('procedure t%d()\n\tputs(1, "f%d #0\\n")\n\ttry\n\t\tnote(f%d(%s))\n\tcatch e\n\t\tputs(1, "ERR " & e.message & "\\n")\n\tend try\nend procedure\nt%d()'%(k,k,k,', '.join(arg),k))
