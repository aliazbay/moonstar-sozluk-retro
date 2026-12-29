import struct,os,sys
from PIL import Image,ImageDraw
import io
d=open(sys.argv[1],'rb').read()
ne=struct.unpack_from('<H',d,0x3c)[0];rt=ne+struct.unpack_from('<H',d,ne+0x24)[0]
sh=struct.unpack_from('<H',d,rt)[0];p=rt+2;R=[]
while True:
    t,c=struct.unpack_from('<HH',d,p)
    if t==0:break
    p+=8
    for i in range(c):
        o,l,f,n=struct.unpack_from('<HHHH',d,p);p+=12
        R.append((t&0x7fff,n&0x7fff,d[o<<sh:(o<<sh)+(l<<sh)]))
def z(b,q):
    e=b.index(0,q);return b[q:e].decode('cp1254','replace'),e+1
ims=[]
for t,n,b in R:
    if t==4:
        q=4;depth=0;ends=[]
        def menu(q,dep):
            while True:
                f=struct.unpack_from('<H',b,q)[0];q+=2;i=None
                if not f&0x10:i=struct.unpack_from('<H',b,q)[0];q+=2
                s,q=z(b,q);print('  '*dep+(s or '---'),i or '')
                if f&0x10:q=menu(q,dep+1)
                if f&0x80:return q
        print('MENU');menu(4,1)
    if t==5:
        st,c,x,y,w,h=struct.unpack_from('<IBHHHH',b,0);q=13
        def so(q):
            if b[q]==0xff:return '#%d'%struct.unpack_from('<H',b,q+1)[0],q+3
            return z(b,q)
        m,q=so(q);cl,q=so(q);ti,q=z(b,q)
        if st&0x40:q+=2;fn,q=z(b,q)
        print('DLG',n,repr(ti),cl,w,h)
        for _ in range(c):
            x,y,w,h,i,s=struct.unpack_from('<HHHHHI',b,q);q+=14
            if b[q]&0x80:k={0x80:'BTN',0x81:'EDIT',0x82:'TXT',0x83:'LIST',0x84:'SCR',0x85:'COMBO'}.get(b[q]);q+=1
            else:k,q=z(b,q)
            tx,q=so(q);q+=1+b[q]
            print('   ',k,repr(tx),i,(x,y,w,h))
    if t==6:
        q=0
        for k in range(16):
            l=b[q];s=b[q+1:q+1+l];q+=1+l
            if l:print('STR',(n-1)*16+k,s.decode('cp1254','replace'))
    if t==2:
        hs=struct.unpack_from('<I',b,0)[0]
        if hs==40:bc=struct.unpack_from('<H',b,14)[0];u=struct.unpack_from('<I',b,32)[0];pal=(u or(1<<bc if bc<=8 else 0))*4
        else:bc=struct.unpack_from('<H',b,10)[0];pal=(1<<bc)*3
        im=Image.open(io.BytesIO(b'BM'+struct.pack('<IHHI',14+len(b),0,0,14+hs+pal)+b)).convert('RGB');ims.append((n,im))
    if t==3:
        # Simge: renkli resim, altında 1 bitlik saydamlık maskesi (boy iki katı yazılı)
        hs,w,h2,_,bc=struct.unpack_from('<IiiHH',b,0);h=h2//2;pal=(1<<bc)*4
        satir=(w*bc+31)//32*4
        baslik=struct.pack('<IiiHH',hs,w,h,1,bc)+b[16:hs]
        renk=Image.open(io.BytesIO(b'BM'+struct.pack('<IHHI',14+len(b),0,0,14+hs+pal)+baslik+b[hs:])).convert('RGBA')
        maske=b[hs+pal+satir*h:];ms=(w+31)//32*4
        for y in range(h):
            for x in range(w):
                if maske[(h-1-y)*ms+x//8]>>(7-x%8)&1:renk.putpixel((x,y),(0,0,0,0))
        os.makedirs(sys.argv[2]+'/ikon',exist_ok=True);renk.save(sys.argv[2]+'/ikon/%d.png'%n)
S=Image.new('RGB',(1150,900),(255,0,255));D=ImageDraw.Draw(S);x=y=0;rh=0
for n,im in ims:
    w=max(im.width,28)
    if x+w>1150:x=0;y+=rh+14;rh=0
    D.text((x,y),str(n),fill=(255,255,255));S.paste(im,(x,y+11));x+=w+4;rh=max(rh,im.height)
S.save(sys.argv[2]+'/tum-bitmapler.png')
for n,im in ims: im.save(sys.argv[2]+'/bitmap/%d.png'%n)
