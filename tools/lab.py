"""Labels of the last build and a machine with the demo running in it."""
import os,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0,R+'/tools')
from vmon import Vice
L={}
for l in open(R+'/build/demo.lbl'):
    k,_,x=l.partition('='); x=x.strip()
    if x[:1]=='$': L[k.strip()]=int(x[1:],16)
    elif x.isdigit(): L[k.strip()]=int(x)
class Demo(Vice):
    def __init__(s,port=6502,prg=R+'/build/flashover.prg',**k):
        super().__init__(['-autostartprgmode','1','-autostart',prg],port=port,**k); s.s.settimeout(200)
        b=s.bp(L['main']); s.run_to_stop(); s.bpdel(b)
    def b(s,n,d=0): return s.mem(L[n]+d,L[n]+d)[0]
    def frm(s,n=1): s.frames(L['botirq'],n)
