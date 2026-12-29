"""MTU.TRK icindeki Ingilizce -> Turkce sozlugu cozer.
Kullanim: python3 araclar/ingilizce_sozcukler.py orijinal cikti/ingilizce-turkce.tsv
Dizin: 677 adet 3 baytlik LE ofset (26x26 ilk iki harf + bitis), taban 2031.
Kayit: [bayrak][harfler][0xFF][tanim adresi: hi, lo, mid]
Bayrak: alt 5 bit = onceki sozcukle ortak harf (ilk iki harf haric); bit5 = buyuk harfle baslar; bit7 = ilk bayt ek tablosu kodu, sona eklenir.
Ek tablosu MTU.EXE icinde, NUL ile ayrilmis metinler ('ability' ile baslar).
Tanim: adres + 2031'de [uzunluk u16 LE][CP857 metin]. '|' = es karsilik ayraci, 0xFF = yeni anlam, diger kontrol baytlari {xx} olarak yazilir."""
import sys
kl,out=sys.argv[1:3]
e=open(kl+'/MTU.EXE','rb').read();d=open(kl+'/MTU.TRK','rb').read()
i=e.index(b'ability\0ibility\0');tok=[x.decode('latin1') for x in e[i:e.index(b'.SOZ',i)].split(b'\0')]
B=2031;idx=[int.from_bytes(d[k:k+3],'little') for k in range(0,B,3)]
G=[];hizasiz=0
for k in range(676):
    q,b=B+idx[k],B+idx[k+1];r=[]
    while q<b:
        x=d.index(b'\xff',q+1);r.append((d[q],d[q+1:x],d[x+1]<<16|d[x+2]|d[x+3]<<8));q=x+4
    hizasiz+=q!=b
    if r:G.append((chr(97+k//26)+chr(97+k%26),r))
def coz(base):
    w=[]
    for pre,r in G:
        prev=''
        for f,s,p in r:
            t=''
            if f&128:
                c=s[0]-base;t=tok[c] if 0<=c<len(tok) else '?';s=s[1:]
            prev=prev[:f&31]+s.decode('cp857','replace')+t;x=pre+prev;w.append((x[0].upper()+x[1:] if f&32 else x,p))
    return w
key=lambda s:''.join(c for c in s.lower() if c.isalnum())
def puan(w):return sum(key(a[0])<=key(b[0]) for a,b in zip(w,w[1:]))/len(w)
best=max(range(0,32),key=lambda b:puan(coz(b)));w=coz(best)
def tanim(p):
    n=d[B+p]|d[B+p+1]<<8;t=d[B+p+2:B+p+2+n]
    return ''.join('\u2022' if c==255 else '{%02x}'%c if c<32 else bytes([c]).decode('cp857','replace') for c in t)
S=[(a,tanim(p) if p else '') for a,p in w]
open(out,'w',encoding='utf-8').write('\n'.join('\t'.join(x) for x in S)+'\n')
son=max(p for _,p in w);print('dosya sonu tutuyor:',B+son+2+(d[B+son]|d[B+son+1]<<8)==len(d))
print('sozcuk',len(w),'ek tabani',best,'alfabetik uyum %.4f'%puan(w),'hizasiz grup',hizasiz,'cozulemeyen',sum('?' in a for a,_ in w),'adres sirali %.4f'%(sum(a[1]<b[1] for a,b in zip(w,w[1:]))/len(w)))
