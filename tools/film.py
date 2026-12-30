#!/usr/bin/env python3
"""film.py OUT PORT FIRST COUNT [PRG]: every picture of a stretch to OUT.mkv, sound registers to OUT.reg"""
import sys,struct,subprocess,time; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from lab import *
out,port,first,count=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
v=Demo(port=port,prg=sys.argv[5] if len(sys.argv)>5 else R+'/build/flashover.prg')
p=v.cmd(0x91,b'\1'); n=struct.unpack('<H',p[:2])[0]; pal=[];q=2
for i in range(n): pal.append(p[q+1:q+4]); q+=p[q]+1
import numpy as np
pal=np.vstack([np.frombuffer(b''.join(pal),np.uint8).reshape(-1,3),np.zeros((256-len(pal),3),np.uint8)])
ff=None; reg=open(out+'.reg','wb'); log=open(out+'.log','w'); t0=time.time()
try:
    k=v.bp(L['botirq'])
    if first: 
        for _ in range(first): v.run_to_stop()
    for f in range(count):
        v.run_to_stop()
        reg.write(v.mem(0xff0e,0xff12)); print(first+f,v.b('scn'),v.b('msc'),v.b('bar'),file=log)
        r=v.cmd(0x84,b'\1\0'); o=struct.unpack('<I',r[:4])[0]
        dw,dh,ox,oy,iw,ih=struct.unpack('<HHHHHH',r[4:16])
        a=np.frombuffer(r[-dw*dh:],np.uint8).reshape(dh,dw)[oy:oy+ih,ox:ox+iw]
        if ff is None: ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{iw}x{ih}','-r','50','-i','-','-c:v','libx264rgb','-qp','0','-preset','ultrafast',out+'.mkv'],stdin=subprocess.PIPE)
        ff.stdin.write(pal[a].tobytes())
    print('done',count,round(time.time()-t0,1),'s')
finally:
    if ff: ff.stdin.close(); ff.wait()
    v.quit()
