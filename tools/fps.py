"""fps.py : pictures a second in every scene (calls of its frame routine)"""
import os,sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from lab import *
names='melt erup magm spar obsi embe twis vent fire curt aftr'.split()
def one(i):
    import subprocess
    v=Demo(port=7100+i,prg='/tmp/f%d.prg'%i)
    try:
        v.frm(200); f0=v.mem(L['frames'],L['frames'])[0]; k=v.bp(L['f_'+names[i]]); t=0;n=30;p=f0
        for _ in range(n):
            v.run_to_stop(); f=v.b('frames'); t+=(f-p)&255; p=f
        return names[i],round(50*n/t,1)
    finally: v.quit()
if __name__=='__main__':
    import subprocess
    from concurrent.futures import ThreadPoolExecutor
    for i in range(11):
        subprocess.run(['make','-s','-C',R,'SCENE=%d'%i],check=True,capture_output=True); os.rename(R+'/build/flashover.prg','/tmp/f%d.prg'%i)
    with ThreadPoolExecutor(4) as e:
        for r in e.map(one,range(11)): print(*r)
