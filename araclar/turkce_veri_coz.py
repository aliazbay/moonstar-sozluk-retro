"""MoonStar'in Turkce verisini cozer: sozcukler, Turkce-Ingilizce, es anlamlilar, kullanici sozlugu.
Kullanim: python3 turkce_veri_coz.py <orijinal klasoru> <cikti klasoru>

MTU.TUR  @12: 33 u16 (ek dizini) + 1025 u16 (ilk iki harf -> sozcuk no), @2128: 3218 ek x 14 bayt,
         @47180: 26775 sozcuk x 4 bayt, sonra 62800 baytlik harf havuzu, sonra 910 x 4 bayt (sinif tablosu, cozulmedi).
  Sozcuk: [sinif][uzunluk<<3 | bit2 | sinifin ust 2 biti][havuz ofseti u16]. Ilk iki harf dizinden gelir.
  bit2 = uzunluk 3-22 iken son harf MTU.EXE'deki 32 baytlik tablodan (0x1b388) gecer: n,s,v->t; l,r->n; g->k ...
  Uzunluk <=2: harfler ofset alaninda. >=23: n=3+(u-23)//3 harf; (u-23)%3 = 0 sola dondurulmus, 1 saga dondurulmus, 2 ters.
MTU.ING / MTU.TES: 32000 x 3 bayt ofset (sozcuk no ile), sonra kayitlar.
  Terim: [bayrak][zincir...]. Zincir = u16 LE, bit15 = devam; ilki sozcuk no, digerleri ek no.
  bayrak bit4-5 = ek sozcuk sayisi (bosluklu terim). 0xC0 = bkz, 0xFF = yumusamis govde, asil bicime gonderir.
  TES: bayrak 0x4x/0x8x = yeni baslik (govde + ek). Alt 4 bit = grup: 0-4 n.Anlam, 5-6 Mecaz, 7-8 Argo, 9 Renk, 10 Turemis,
       12-15 = uzmanlik alani (grup degisince ardindan 0 tabanli alan bayti gelir). 5-9 yorumu orneklerden cikarildi.
  ING: terimden sonra karsiliklar: [tur][kullanim kodu, bit4 varsa][alan, 1 tabanli, bit5 varsa][metin, son baytta bit7].
       tur bit6 = yeni numarali anlam."""
import struct,sys,os
kl,out=sys.argv[1:3];oku_=lambda f:open(os.path.join(kl,f),'rb').read()
t=oku_('MTU.TUR');e=oku_('MTU.EXE')
al='abcçdefgğhıijklmnoöpqrsştuüvwxyz'
SAP={0x20:'â',0x2b:'î',0x2a:'î',0x39:'û',0x3a:'û',0x25:'ê',0x24:'ê',0x31:'ô',0x32:'ô'}
harf=lambda b:''.join(al[c] if c<32 else SAP.get(c,'{%02x}'%c) for c in b)
T=struct.unpack_from('<1025H',t,78);V=struct.unpack_from('<33H',t,12);W=47180
SON=e[0x1b388:0x1b388+32]
assert SON[:4]==bytes([10,19,3,3])
def degis(b):return b[:-1]+bytes([SON[b[-1]&31]])
def govde(e4,h):
    a,b,lo,hi=e4;o=lo|hi<<8;L=b>>3
    if L<=2:return harf(bytes([lo,hi])[:L])
    if L<23:return harf(degis(h[o:o+L]) if b&4 else h[o:o+L])
    n=3+(L-23)//3;k=(L-23)%3;s=harf(h[o:o+n])
    return s[-1:]+s[:-1] if k==0 else s[1:]+s[:1] if k==1 else s[::-1]
P=W+26775*4;H=t[P:P+62800]
S=[al[i//32]+al[i%32]+govde(t[W+4*k:W+4*k+4],H) for i in range(1024) for k in range(T[i],T[i+1])]
CIFT={'ğ':'k','b':'p','c':'ç','d':'t'}
sert=lambda s:s[:-1]+CIFT.get(s[-1],s[-1])
EK=[]
for i in range(3218):
    r=t[2128+14*i:];L=r[0]&31;o=r[1]|r[2]<<8;h=H[o:o+L];EK.append(harf(r[1:1+L]) if L<=2 else harf(degis(h) if r[0]&128 else h))
def tablo(f):
    d=oku_(f);o=[int.from_bytes(d[i*3:i*3+3],'little') for i in range(32000)]+[len(d)]
    return [d[o[i]:o[i+1]] for i in range(26775)]
TES,ING=tablo('MTU.TES'),tablo('MTU.ING')
a=e.index(b'to make \0');KOD=[x.decode('latin1') for x in e[a:e.index(b'ability\0ibility',a)].split(b'\0')][:-1]
a=e.index(b'Anatomi\0');ALAN=[x.decode('cp857') for x in e[a:e.index(b'to make \0')].split(b'\0')][:32]
NOK={3:' ',8:',',10:'?',18:'/',23:'(',0x37:')',0x28:"'",0x32:'-',0x23:'.',0x2b:'!',0x3a:'é'}
def en(b):
    return ''.join(NOK[c] if c in NOK else al[c] if c<32 else al[c-32].upper() if c<64 else KOD[c-64] for c in b)
def zincir(b,q):
    r=[]
    while 1:
        w=b[q]|b[q+1]<<8;q+=2;r.append(w&0x7fff)
        if not w>>15:return r,q
SERT={}
for tb in (TES,ING):
    for i,b in enumerate(tb):
        if b[:1]==b'\xff':SERT[i]=zincir(b,1)[0][0]
EKS=set(EK)
YAKIN={}
for i,w in enumerate(S):
    if w[-1] in CIFT and sert(w) in (S[max(0,i-2):i+3]):YAKIN[i]=sert(w)
def yalin(i):                 # eksiz duran sozcuk: yumusamis govde degil asil bicim
    if i in YAKIN:return YAKIN[i]
    j=SERT.get(i)
    return S[j] if j is not None and S[j]==sert(S[i]) else S[i]
def terim(p):
    o=[]
    for c in p:
        if len(c)==1:o.append(yalin(c[0]));continue
        x=EK[c[-1]]
        if x[-1]=='ğ' or x[-1] in CIFT and sert(x) in EKS:x=sert(x)
        o.append(S[c[0]]+''.join(EK[k] for k in c[1:-1])+x)
    return ' '.join(o)
HATA=[]
def baslik(i,p,b,f):
    if p[0][0]<3218 and all(x<3218 for x in p[0][1:]):return terim([[i]+p[0]]+p[1:])
    HATA.append((i,S[i],hex(f),p,b.hex(' ')[:90]));return S[i]
def tes(i):
    b=TES[i];q=0;bas=S[i];onceki=None;alan=0
    while q<len(b):
        f=b[q];q+=1
        if f>=0xc0:
            c,q=zincir(b,q);yield (S[i],'bkz' if f==0xc0 else 'asil',None,terim([c]));continue
        n=f&15
        if n>=12 and n!=onceki:alan=b[q];q+=1
        onceki=n
        p=[]
        for _ in range(1+(f>>4&3)):
            c,q=zincir(b,q);p.append(c)
        if f>>6:onceki=None if n<12 else n;bas=baslik(i,p,b,f);continue
        yield (bas,(ALAN[alan] if alan<32 else f'alan {alan}') if n>=12 else f'{n+1}.Anlam' if n<5 else {5:'Mecaz',6:'Mecaz 2',7:'Argo',8:'Argo 2',9:'Renk',10:'Türemiş'}.get(n,f'grup {n}'),None,terim(p))
def ing(i):
    b=ING[i];q=0
    while q<len(b):
        f=b[q];q+=1;p=[]
        for _ in range(1 if f>=0xc0 else 1+(f>>4&3)):
            c,q=zincir(b,q);p.append(c)
        if f>=0xc0:continue
        k=[]
        while q<len(b) and b[q]&0x80:
            tur=b[q];q+=1;s=q
            while b[q]<0x80:q+=1
            h=bytes(b[s:q])+bytes([b[q]&0x7f]);q+=1;kul=al_=0
            if tur&0x10:kul=h[0];h=h[1:]
            if tur&0x20:al_=h[0];h=h[1:]
            k.append((tur&0x40,en(h),kul,ALAN[al_-1] if 0<al_<33 else ''))
        yield terim(p),k
sirala=lambda s:[al.index({'â':'a','î':'i','û':'u','ê':'e','ô':'o'}.get(c,c)) if c!=' ' else -1 for c in s if c==' ' or c in al or c in 'âîûêô']
TE={}
for i in range(26775):
    for b,k in ing(i):
        TE.setdefault(b,[]) 
        for x in k:
            if x not in TE[b]:TE[b].append(x)
TE={k:v for k,v in TE.items() if v}
with open(os.path.join(out,'turkce-ingilizce.tsv'),'w',encoding='utf8') as f:
    for k in sorted(TE,key=sirala):
        v=TE[k];f.write(k+'\t'+'|'.join(('•' if y else '')+m for y,m,_,_ in v)+'\t'+'|'.join(a for *_,a in v).strip('|')+'\n')
ES={};BK={};YARIM=[]
def tes_guvenli(i):
    try:yield from tes(i)
    except IndexError:YARIM.append(S[i])
for i in range(26775):
    for b,g,_,x in tes_guvenli(i):
        if g=='bkz':BK.setdefault(b,x)
        elif g!='asil':
            L=ES.setdefault(b,{}).setdefault(g,[])
            if x not in L:L.append(x)
with open(os.path.join(out,'es-anlamlilar.tsv'),'w',encoding='utf8') as f:
    for k in sorted(set(ES)|set(BK),key=sirala):
        for g,L in ES.get(k,{}).items():f.write(f'{k}\t{g}\t{"|".join(L)}\n')
        if k not in ES:f.write(f'{k}\tbkz\t{BK[k]}\n')
with open(os.path.join(out,'turkce-sozcukler.txt'),'w',encoding='utf8') as f:
    f.write('\n'.join(sorted({yalin(i) for i in range(26775)},key=sirala))+'\n')
z=oku_('MTU.SOZ');n,h=struct.unpack_from('<HH',z,4)
E4=z[len(z)-4*n:];hv=z[len(z)-4*n-h:len(z)-4*n]
if __name__=='__main__':
    print('yarim kalan kayit',YARIM)
    if HATA:print('uyari: okunamayan baslik',len(HATA),HATA[:12])
    print('sozcuk',len(S),'T-I baslik',len(TE),'es baslik',len(ES),'bkz',len(BK),'bkz hedefi yok',sum(v not in ES for v in BK.values()))
    print('SOZ',n,h,len(z)-8-h-4*n,[harf(hv[(E4[4*i+2]|E4[4*i+3]<<8):][:E4[4*i+1]>>3]) for i in range(12)],E4[:24].hex(' '),z[:12].hex(' '))
