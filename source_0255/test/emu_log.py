import struct,os,sys,random
from unicorn import *; from unicorn.arm_const import *
from elftools.elf.elffile import ELFFile
STOCK='base/wirelessadapter.eu0255.stock'; NEW='outlog/wirelessadapter.eu0255_cover'
R=[UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_R2,UC_ARM_REG_R3,UC_ARM_REG_R4,UC_ARM_REG_R5,UC_ARM_REG_R6,UC_ARM_REG_R7,UC_ARM_REG_R8,UC_ARM_REG_R9,UC_ARM_REG_R10,UC_ARM_REG_R11,UC_ARM_REG_R12]
PARSE=0x1737e4; RET=0x7f0000; LIB=0x1000000; STK=0x9000000
class M:
    def __init__(s,path,lib=True,rename_ok=True):
        s.u=Uc(UC_ARCH_ARM,UC_MODE_ARM); d=open(path,'rb').read(); e=ELFFile(open(path,'rb'))
        s.u.mem_map(0x100000,0x400000); 
        for p in e.iter_segments():
            if p['p_type']=='PT_LOAD': s.u.mem_write(p['p_vaddr'],d[p['p_offset']:p['p_offset']+p['p_filesz']])
        s.u.mem_map(0x7f0000,0x1000); s.u.mem_map(STK-0x100000,0x200000); s.u.mem_map(0x5000000,0x200000); s.u.mem_map(LIB,0x10000)
        s.files={}; s.fds={}; s.log=[]; s.calls=[]; s.rename_ok=rename_ok; s.trap={}
        lb=ELFFile(open('test/fakelibc.so','rb')); ld=open('test/fakelibc.so','rb').read()
        for p in lb.iter_segments():
            if p['p_type']=='PT_LOAD': s.u.mem_write(LIB+p['p_vaddr'],ld[p['p_offset']:p['p_offset']+p['p_filesz']])
        ls={x.name:LIB+x['st_value'] for x in lb.get_section_by_name('.dynsym').iter_symbols() if x['st_value']}
        dyn=e.get_section_by_name('.dynsym'); n=0
        for r in e.get_section_by_name('.rel.plt').iter_relocations():
            nm=dyn.get_symbol(r['r_info_sym']).name; a=LIB+0x8000+4*n; n+=1
            if nm=='open' and lib: a=ls['open']
            if nm=='open' and not lib: a=0x3f0800   # not bound yet = still an address inside the program itself
            s.trap[a]=nm; s.u.mem_write(r['r_offset'],struct.pack('<I',a))
        s.trap[ls['unlink']]='unlink'; s.trap[0x1201e8]='HIFLOG'
        s.u.hook_add(UC_HOOK_CODE,s.code)
        s.stop_at=None; s.snap=None
    def cs(s,a):
        b=bytearray()
        while True:
            c=s.u.mem_read(a+len(b),1)[0]
            if not c: return b.decode('latin1')
            b.append(c)
    def code(s,u,a,size,_):
        if a==s.stop_at:
            s.snap=[u.reg_read(x) for x in R]+[u.reg_read(UC_ARM_REG_SP),u.reg_read(UC_ARM_REG_LR)]; u.emu_stop(); return
        nm=s.trap.get(a)
        if not nm: return
        r=[u.reg_read(x) for x in R[:4]]; ret=0
        if nm=='HIFLOG':
            f=s.cs(r[2]); sp=u.reg_read(UC_ARM_REG_SP); v=[r[3]]+list(struct.unpack('<2I',bytes(u.mem_read(sp,8)))); s.log.append((f%tuple(v[:f.count('%')])).strip())
        elif nm=='open':
            p=s.cs(r[0]); fl=r[1]
            if fl&0x100 or p in s.files:
                if fl&0x200 or p not in s.files: s.files[p]=b''
                ret=3+len(s.fds); s.fds[ret]=p
            else: ret=0xffffffff
        elif nm=='write': s.files[s.fds[r[0]]]+=bytes(u.mem_read(r[1],min(r[2],4096))); ret=min(r[2],4096)
        elif nm=='close': ret=0
        elif nm=='unlink': ret=0 if s.files.pop(s.cs(r[0]),None) is not None else 0xffffffff
        elif nm=='rename':
            if s.rename_ok: s.files[s.cs(r[1])]=s.files.pop(s.cs(r[0]))
            else: ret=0xffffffff
        elif nm=='snprintf':
            f=s.cs(r[2]); sp=u.reg_read(UC_ARM_REG_SP); v=[r[3]]+list(struct.unpack('<8I',bytes(u.mem_read(sp,32)))); a=[]
            for c in f.split('%')[1:]: x=v.pop(0); a.append(s.cs(x) if c[0]=='s' else x)
            o=(f.replace('%u','%d')%tuple(a)).encode()[:r[1]-1]; u.mem_write(r[0],o+b'\0'); ret=len(o)
        elif nm=='memcpy': u.mem_write(r[0],bytes(u.mem_read(r[1],r[2]))); ret=r[0]
        else: raise SystemExit('unexpected import '+nm)
        s.calls.append(nm); u.reg_write(R[0],ret)
        for x in R[1:4]+[R[12]]: u.reg_write(x,0xdead0000)          # caller-saved registers are lost in a call
        u.reg_write(UC_ARM_REG_PC,u.reg_read(UC_ARM_REG_LR))
    def frame(s,buf,sending=0,hdr=1,stop=None):
        T=0x5000000; B=0x5010000; RES=0x5020000
        s.u.mem_write(T,b'\0'*0x200); s.u.mem_write(T+0x15,bytes([hdr])); s.u.mem_write(RES,b'\xee'*16)
        s.u.mem_write(B,buf+b'\xcc'*64)
        sp=STK; s.u.mem_write(sp,struct.pack('<I',sending))
        for i,x in enumerate(R): s.u.reg_write(x,0xa0000000+i)
        for x,v in zip(R,(RES,T,B,len(buf))): s.u.reg_write(x,v)
        s.u.reg_write(UC_ARM_REG_SP,sp); s.u.reg_write(UC_ARM_REG_LR,RET); s.stop_at=stop; s.snap=None
        s.u.emu_start(PARSE,RET,count=3000000)
        if s.snap is None:
            assert s.u.reg_read(UC_ARM_REG_PC)==RET and s.u.reg_read(UC_ARM_REG_SP)==sp
            assert [s.u.reg_read(x) for x in R[4:12]]==[0xa0000000+i for i in range(4,12)],'callee-saved registers changed'
            return bytes(s.u.mem_read(RES,16))
def F(op,pl,hdr=1):
    f=struct.pack('<HH',op,len(pl))+pl
    return (b'\x00'+struct.pack('<H',len(f)) if hdr==2 else struct.pack('<H',len(f))+b'\0')+f if hdr else f
def send(m,pic,hdr=1,total=None,status=0,skip=None,step=200):
    out=[m.frame(F(0x21f0,struct.pack('>I',len(pic) if total is None else total)+b'1000001',hdr),hdr=hdr)]
    q=0
    for o in range(0,len(pic),step):
        c=pic[o:o+step]
        if q!=skip: out.append(m.frame(F(0x21f1,struct.pack('>HH',q&0xffff,len(c))+c,hdr),hdr=hdr))
        q+=1
    out.append(m.frame(F(0x21f2,bytes([status])+struct.pack('>I',len(pic)),hdr),hdr=hdr)); return out
J='/tmp/btcover.jpg'; random.seed(1)
def jpg(n): return b'\xff\xd8\xff\xe0'+random.randbytes(n-6)+b'\xff\xd9'
def ok(name,c): print(('PASS ' if c else 'FAIL ')+name); ok.bad+=not c
ok.bad=0
for hdr in (1,0):
    for lib,ren in ((1,1),(1,0),(0,1),(0,0)):
        m=M(NEW,lib,ren); p=jpg(23456); res=send(m,p,hdr)
        ok('picture arrives whole: link header %d, unlink found %d, rename works %d  [%s]'%(hdr,lib,ren,m.log[-1]), m.files.get(J)==p and not m.files.get(J+'.new'))
        ok('  result as for an unknown message, 12 bytes only', all(r[2:12]==b'\0'*10 and r[12:]==b'\xee'*4 for r in res) and res[0][:2]==b'\xf0\x21')
        p2=jpg(9000); send(m,p2,hdr); ok('  second song replaces the first',m.files.get(J)==p2)
        send(m,b'',hdr,status=2); ok('  "no picture for this song" removes it',not m.files.get(J))
m=M(NEW)
p=jpg(0x40000); send(m,p); ok('largest picture 262144 bytes',m.files.get(J)==p)
send(m,jpg(0x40000+1)); ok('one byte too many: refused, no file',J not in m.files)
send(m,jpg(5000),skip=3); ok('lost piece: refused, no file',J not in m.files)
send(m,jpg(5000),total=6000); ok('wrong total: refused',J not in m.files)
send(m,jpg(5000),status=1); ok('failed status: refused',J not in m.files)
send(m,b'GIF8'+b'x'*500); ok('not a JPEG: refused',J not in m.files)
m.frame(F(0x21f1,struct.pack('>HH',0,65535)+b'x'*10)); m.frame(F(0x21f1,b'')); m.frame(F(0x21f2,b'')); m.frame(F(0x21f0,b'')); ok('broken frames: no crash, no file',J not in m.files)
for bad in (b'',b'\x01',b'\x01\x02\x03',b'\x01\x02\x03\x04\x05\x06'): m.frame(bad,stop=0x1737e8); assert m.snap
ok('too short buffers go on to the original parser',True)
# every other message, received or sent: same registers at the 2nd instruction of the original function
s0=M(STOCK); n=0; bad=0
for op in list(range(0x0400,0x0480))+list(range(0x2100,0x21f0))+list(range(0x21f4,0x2210))+[0,0xffff]:
    for snd in (0,1):
        for hdr in (1,0):
            f=F(op,bytes(random.randbytes(20)),hdr); a=M.frame(s0,f,snd,hdr,0x1737e8); x=s0.snap; m.frame(f,snd,hdr,0x1737e8); n+=1; bad+=x!=m.snap
for op in (0x21f0,0x21f1,0x21f2,0x21f3): 
    f=F(op,b'x'*20); s0.frame(f,1,1,0x1737e8); m.frame(f,1,1,0x1737e8); n+=1; bad+=s0.snap!=m.snap
ok('%d other messages reach the original parser with identical registers and stack'%n,bad==0)
p=jpg(4000); send(m,p)
m.frame(F(0x0409,b'\0'+b'\1\2\3\4\5\6'+b'\0'+struct.pack('>I',1)+b'\0'),stop=0x1737e8); ok('disconnect of function 1 only: picture stays',m.files.get(J)==p)
m.frame(F(0x0409,b'\0'+b'\1\2\3\4\5\6'+b'\0'+struct.pack('>I',8)+b'\0'),stop=0x1737e8); ok('music disconnect: picture removed',J not in m.files)
send(m,p); m.frame(F(0x0401,b'\0'*17),stop=0x1737e8); ok('module restart: picture removed',J not in m.files)
L='/tmp/btcover.txt'
m=M(NEW); p=jpg(700)
stg=lambda s,a,b,c: m.frame(F(0x21f3,struct.pack('>BBHI',s,a,b,c)))
r=stg(1,0,1,1); ok('stage frame is taken',r[:2]==b'\xf3\x21')
stg(2,0,0x1021,0x01060147); stg(3,0,0,0x1021); stg(4,1,7,1); send(m,p); stg(5,0xa0,0,700)
print(m.files[L].decode())
want='1 stage 1 0 1 1|2 stage 2 0 4129 17170759|3 stage 3 0 0 4129|4 stage 4 1 7 1|5 start 700 0 0 0|6 end 0 700 4 0|7 written 700 0 0 0|8 stage 5 160 0 700|'
ok('log text exactly as reported',m.files[L].decode().replace('\n','|')==want)
m.frame(F(0x21f3,b'')); m.frame(F(0x21f3,b'\1\2')); ok('short stage frames: no line, no crash',m.files[L].decode().replace('\n','|')==want)
for i in range(1500): stg(4,0,65535,0xffffffff)
x=m.files[L].decode().split('\n'); ok('1500 more reports: log stays under 8 KB (%d), whole lines, newest last'%len(m.files[L]),len(m.files[L])<=8192 and x[-1]=='' and all(len(q.split())==6 for q in x[:-1]) and x[-2].startswith('1508 '))
send(m,p); ok('picture still arrives with a full log',m.files.get(J)==p)
print('FAILED: %d'%ok.bad); sys.exit(ok.bad>0)
