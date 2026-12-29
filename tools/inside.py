"""python3 tools/inside.py <a .pck>: what is in the packed game, biggest first."""
import struct,sys
d=open(sys.argv[1],'rb').read(); p=struct.unpack('<Q',d[32:40])[0]; n=struct.unpack('<I',d[p:p+4])[0]; p+=4; L=[]
for _ in range(n):
    l=struct.unpack('<I',d[p:p+4])[0]; nm=d[p+4:p+4+l].rstrip(b'\0').decode(); p+=4+l; o,s=struct.unpack('<QQ',d[p:p+16]); p+=36; L.append((s,nm))
for s,nm in sorted(L,reverse=True)[:26]: print(s,nm.split('-')[0])
print(sum(s for s,_ in L),len(L),'textures',sum(s for s,n in L if n.endswith('.ctex')))
