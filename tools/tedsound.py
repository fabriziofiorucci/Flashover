#!/usr/bin/env python3
"""tedsound.py in.reg out.wav : plays the sound registers noted once a frame (by film.py) as the TED would"""
import sys,wave,numpy as np
d=np.frombuffer(open(sys.argv[1],'rb').read(),np.uint8).reshape(-1,5).astype(int)
R=44100; CK=110840.5
per=CK/50
c1=c2=1; s1=s2=0; sh=0; 
buf=np.zeros(int(per*len(d))+10,np.float32); pos=0
for k,(a,b,c,v,e) in enumerate(d):
    n=int(per*(k+1))-pos; vol=min(v&15,8)/8
    r1=(1023-(a|(e&3)<<8))or 1024; r2=(1023-(b|(c&3)<<8))or 1024
    # voice 1
    t=np.arange(n); 
    x=(t+(r1-c1 if c1<=r1 else 0)); f=(x//r1); w1=(s1+f)&1; c1=r1-((n+(r1-c1 if c1<=r1 else 0))%r1); s1=int((s1+ (n+x[0])//r1)&1)
    x2=(t+(r2-c2 if c2<=r2 else 0)); f2=(x2//r2); w2=(s2+f2)&1; steps=int((n+x2[0])//r2); c2=r2-int((n+x2[0])%r2); s2=(s2+steps)&1
    ns=np.empty(steps+1,np.uint8)
    for i in range(steps+1):
        ns[i]=~sh&1
        if i<steps: sh=((sh<<1)+(1^(sh>>7&1)^(sh>>5&1)^(sh>>4&1)^(sh>>1&1)))&255
    o=np.zeros(n,np.float32)
    if v&16: o+=w1
    if v&0x20: o+=w2
    elif v&0x40: o+=ns[f2]
    buf[pos:pos+n]=o*vol; pos+=n
buf=buf[:pos]
# down to 44100 by averaging, then the DC out
cs=np.concatenate([[0],np.cumsum(buf,dtype=np.float64)]); N=int(pos/CK*R); e=np.arange(N+1)*CK/R
i=e.astype(int); fr=e-i; i=np.minimum(i,pos-1); y=cs[i]+fr*(cs[np.minimum(i+1,pos)]-cs[i]); s=np.diff(y)/(CK/R)
from math import exp
a=exp(-2*np.pi*25/R); z=np.empty_like(s); px=py=0.
for j in range(N):
    py=a*(py+s[j]-px); px=s[j]; z[j]=py
z*=0.45
w=wave.open(sys.argv[2],'wb'); w.setparams((1,2,R,N,'NONE','')); w.writeframes((np.clip(z,-1,1)*32767).astype('<i2').tobytes()); w.close(); print(N/R,'s')
