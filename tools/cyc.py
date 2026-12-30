"""cyc.py label off n : line and cycle at each pass of an address"""
import sys,struct; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from lab import *
import random; v=Demo(port=random.randint(7000,9000),prg=os.environ.get("PRG",R+"/build/flashover.prg"))
try:
    r=v.cmd(0x83,b'\0'); n=struct.unpack('<H',r[:2])[0]; p=2; nm={}
    for i in range(n): nm[r[p+1]]=r[p+4:p+4+r[p+3]].decode(); p+=r[p]+1
    v.frm(20)
    a=L.get(sys.argv[1]) or int(sys.argv[1],16)+int(sys.argv[2],0); v.bp(a); v.run_to_stop(); 
    for i in range(int(sys.argv[3])):
        g=v.regs(); d={nm[k]:x for k,x in g.items()}; print(*(f"{k}={d[k]}" for k in d if k in('LIN','CYC','X')),end=' | ')
        v.run_to_stop()
    print()
finally: v.quit()
