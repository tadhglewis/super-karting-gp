"""Town houses as real shapes: bay windows, framed windows, cornices on brackets, garages and doorways cut into the front, fire escapes, tiled eaves.
city.py calls `front` for a wall on the street and `side` for the others. Everything goes into one mesh for shaders/home.gdshader: the colour is the paint, its alpha says what it is made of (KIND), UV is in metres, UV2.y how much light gets there."""
import numpy as np
KIND=dict(stucco=0,boards=1,brick=2,glass=3,garage=4,trim=5,tile=6,door=7,roof=8,iron=9,awning=10,stone=11,courses=12,copper=13,shards=14,zinc=15)
A=np.array
def tint(c,f): return tuple(float(min(v*f,.95)) for v in c)
class Pen:
    """Draws on one wall. x runs along it, z out of it, y is the height."""
    def __init__(s,k,a,d,o): s.k,s.a,s.d,s.o=k,A(a,float),A(d,float),A(o,float); k.w=getattr(k,'w',[]); s.fine=Pen(k.fine,a,d,o) if getattr(k,'fine',None) else s      # fine: what is too small to see from far away
    def at(s,x,z,y): p=s.a+s.d*x+s.o*z; return [p[0],y,p[1]]
    def quad(s,p,col,kind,uv=None,shade=(1,1,1,1),own=0.):
        q=s.k.k; w,h=np.linalg.norm(np.subtract(p[1],p[0])),np.linalg.norm(np.subtract(p[3],p[0])); s.k.quad(p,uv or [(0,0),(w,0),(w,h),(0,h)],col); s.k.w+=[(own,v) for v in shade]
        for i in range(4): s.k.c[q+i]=(*col,(KIND[kind]+.5)/16)
    def face(s,x0,x1,y0,y1,z,col,kind,shade=(1,1),own=0.,uv0=None): u,v=uv0 or (x0,y0); s.quad([s.at(x0,z,y0),s.at(x1,z,y0),s.at(x1,z,y1),s.at(x0,z,y1)],col,kind,[(u,v),(u+x1-x0,v),(u+x1-x0,v+y1-y0),(u,v+y1-y0)],(shade[0],shade[0],shade[1],shade[1]),own)
    def left(s,x,z0,z1,y0,y1,col,kind,sh=1.): s.quad([s.at(x,z0,y0),s.at(x,z1,y0),s.at(x,z1,y1),s.at(x,z0,y1)],col,kind,shade=[sh]*4)
    def right(s,x,z0,z1,y0,y1,col,kind,sh=1.): s.quad([s.at(x,z1,y0),s.at(x,z0,y0),s.at(x,z0,y1),s.at(x,z1,y1)],col,kind,shade=[sh]*4)
    def up(s,x0,x1,z0,z1,y,col,kind,sh=1.): s.quad([s.at(x0,z1,y),s.at(x1,z1,y),s.at(x1,z0,y),s.at(x0,z0,y)],col,kind,shade=[sh]*4)
    def down(s,x0,x1,z0,z1,y,col,kind,sh=.6): s.quad([s.at(x0,z0,y),s.at(x1,z0,y),s.at(x1,z1,y),s.at(x0,z1,y)],col,kind,shade=[sh]*4)
    def box(s,x0,x1,y0,y1,z0,z1,col,kind='trim',sides='lrud',sh=1.):
        s.face(x0,x1,y0,y1,z1,col,kind,(sh,sh))
        if 'l' in sides: s.left(x0,z0,z1,y0,y1,col,kind,sh*.92)
        if 'r' in sides: s.right(x1,z0,z1,y0,y1,col,kind,sh*.92)
        if 'u' in sides: s.up(x0,x1,z0,z1,y1,col,kind,sh)
        if 'd' in sides: s.down(x0,x1,z0,z1,y0,col,kind,sh*.6)
    def run(s,x0,x1,prof,col,kind='trim',ends=True):
        """A moulding: a list of (out, height) from the bottom up, drawn along the wall."""
        for (z0,y0),(z1,y1) in zip(prof[:-1],prof[1:]): sh=.62 if z1>z0+.05 and y1-y0<z1-z0 else 1.; s.quad([s.at(x0,z0,y0),s.at(x1,z0,y0),s.at(x1,z1,y1),s.at(x0,z1,y1)],col,kind,shade=[sh]*4)
        if ends:
            for (z0,y0),(z1,y1) in zip(prof[:-1],prof[1:]):
                if y1-y0<.02: continue
                s.quad([s.at(x0,0,y0),s.at(x0,z0,y0),s.at(x0,z1,y1),s.at(x0,0,y1)],col,kind); s.quad([s.at(x1,z0,y0),s.at(x1,0,y0),s.at(x1,0,y1),s.at(x1,z1,y1)],col,kind)
def window(p,x,y,w,h,st,seed,z=0.,frame=.11,out=.09,full=True):
    """Glass, with a frame that stands out round it, a sill, and the bar where the two halves of a sash window meet. x is its middle, y its sill."""
    x0,x1,y1=x-w/2,x+w/2,y+h; t=st['sash']; p.face(x0,x1,y,y1,z+.012,(min(w/6,1),min(h/6,1),(st.get('panes',0)+.5)/8),'glass',own=float(seed),uv0=(0,0)); c=st['trim']; f=frame
    p.face(x0-f,x0,y,y1,z+out,c,'trim'); p.face(x1,x1+f,y,y1,z+out,c,'trim'); p.face(x0-f*1.3,x1+f*1.3,y1,y1+f*1.35,z+out*1.25,c,'trim'); p.face(x0-f*1.3,x1+f*1.3,y-f*.9,y,z+out*1.5,c,'trim')
    e=p.fine; e.up(x0-f*1.3,x1+f*1.3,z,z+out*1.5,y,c,'trim'); e.down(x0,x1,z,z+out,y1,c,'trim',.5); e.right(x0,z,z+out,y,y1,c,'trim',.7); e.left(x1,z,z+out,y,y1,c,'trim',.7)
    if full: e.left(x0-f,z,z+out,y,y1,c,'trim',.9); e.right(x1+f,z,z+out,y,y1,c,'trim',.9); e.up(x0-f*1.3,x1+f*1.3,z,z+out*1.25,y1+f*1.35,c,'trim')
    if h<2.4 and w<1.6 and st.get('panes',0) in (0,2): m=y+h*.5; e.face(x0,x1,m-.03,m+.03,z+.05,t,'trim')
    if w>=1.6: n=max(2,round(w/.95)); [e.face(x0+w*i/n-.035,x0+w*i/n+.035,y,y1,z+.05,t,'trim') for i in range(1,n)]
def cornice(p,x0,x1,y,st,big=1.,brackets=True):
    """The top of the front: a board, brackets, and a crown that stands out over them. y is where it ends."""
    b=big; c=st['trim']; p.run(x0,x1,[(.0,y-.95*b),(.07,y-.95*b),(.07,y-.86*b),(.04,y-.84*b),(.04,y-.36*b),(.14,y-.33*b),(.50*b,y-.30*b),(.50*b,y-.17*b),(.60*b,y-.05*b),(.60*b,y),(.0,y+.06)],c)
    e=p.fine
    if brackets:
        n=max(2,round((x1-x0)/(.75 if x1-x0<14 else 1.0)))
        for i in range(n+1):
            x=x0+.12+(x1-x0-.24)*i/n; h=.06; yb,yt=y-.72*b,y-.31*b; q=c
            e.quad([p.at(x-h,.06,yb),p.at(x+h,.06,yb),p.at(x+h,.40*b,yt-.1),p.at(x-h,.40*b,yt-.1)],q,'trim',shade=(.75,.75,.8,.8)); e.face(x-h,x+h,yt-.1,yt,.40*b,q,'trim',(.8,.7)); e.quad([p.at(x-h,.04,yb),p.at(x-h,.07,yb),p.at(x-h,.40*b,yt-.1),p.at(x-h,.04,yt)],q,'trim',shade=[.7]*4); e.quad([p.at(x+h,.07,yb),p.at(x+h,.04,yb),p.at(x+h,.04,yt),p.at(x+h,.40*b,yt-.1)],q,'trim',shade=[.7]*4)
def eaves(p,x0,x1,y,st,deep=1.5,out=.55):
    """A strip of roof tiles along the top of the front."""
    c=st['roof']; r=deep*.42; p.quad([p.at(x0-.15,out,y),p.at(x1+.15,out,y),p.at(x1+.15,-deep,y+r+out*.42),p.at(x0-.15,-deep,y+r+out*.42)],c,'tile',[(0,0),(x1-x0+.3,0),(x1-x0+.3,deep+out),(0,deep+out)]); p.down(x0-.15,x1+.15,0,out,y-.02,st['trim'],'trim',.55); p.face(x0-.15,x1+.15,y-.09,y+.03,out,tint(c,.7),'trim')
    for x,f in ((x0-.15,p.left),(x1+.15,p.right)): a,b,e=p.at(x,out,y),p.at(x,-deep,y),p.at(x,-deep,y+r+out*.42); q=[b,a,e,e] if f==p.left else [a,b,e,e]; p.quad(q,st['wall'],'stucco')
    n=max(2,round((x1-x0)/.8))
    for i in range(n+1): x=x0+.05+(x1-x0-.1)*i/n; p.fine.box(x-.05,x+.05,y-.16,y-.03,0,out-.08,tint(st['trim'],.8),'trim','lrd',.7)
def bay(p,x,w,y0,y1,floors,st,seed,shape='angled',deep=.95):
    """A bay window over the ground floor. floors: (sill height, window height) of each. The top gets a small cornice of its own."""
    sl={'angled':min(deep*.95,w*.29),'square':.0,'round':0}[shape]; k=p.k; c=st.get('baywall',st['wall']); kd=st['kind']; w2=w/2
    if shape=='round': P=[(x-w2*np.cos(t),deep*1.05*np.sin(t)) for t in np.linspace(0,np.pi,5)]
    else: P=[(x-w2,0),(x-w2+sl,deep),(x+w2-sl,deep),(x+w2,0)]
    W=[p.a+p.d*u+p.o*v for u,v in P]; j=0
    for (u,v) in zip(W[:-1],W[1:]):
        L=np.hypot(*(v-u)); d=(v-u)/L; o=A([d[1],-d[0]]); o=o if o@(u+v-2*(p.a+p.d*x-p.o*.5))>0 else -o; q=Pen(k,u,d,o); q.face(0,L,y0,y1,0,c,kd,(.9,.95)); j+=1
        for f,(s,h) in enumerate(floors):
            ww=min(L-(.16 if shape=='round' else .42),2.7 if shape=='square' else 1.5)
            if ww<.35: continue
            window(q,L/2,s,ww,h,st,(seed*7.3+j*.31+f*.77)%1,frame=min(.10,(L-ww)/2-.03),full=False)
            if st.get('panel') and s-y0>.55 and ww>.5: q.face(L/2-ww/2,L/2+ww/2,s-.72,s-.24,.035,st['trim'],'trim')
        for yy,g,h in ((y0,.10,.20),(y1-.34,.12,.12),(y1-.18,.26,.18)): q.face(-g*.45,L+g*.45,yy,yy+h,g,st['trim'],'trim'); q.quad([q.at(-g*.45,g,yy+h),q.at(L+g*.45,g,yy+h),q.at(L,0,yy+h+.03),q.at(0,0,yy+h+.03)],st['trim'],'trim'); q.quad([q.at(0,0,yy),q.at(L,0,yy),q.at(L+g*.45,g,yy),q.at(-g*.45,g,yy)],st['trim'],'trim',shade=[.5]*4)
    m=len(W)//2; up=lambda y,z: [z[0],y,z[1]]
    for y,s in ((y0,-1),(y1,1)):      # The floor under it and the lid on it
        for i in range(1,len(W)-2) if len(W)>4 else [0]:
            f=[W[0],W[i],W[i+1],W[-1]] if len(W)>4 else W
            f=f if s>0 else f[::-1]; p.quad([up(y,z) for z in f],st['trim'],'trim',shade=[.5 if s<0 else 1.]*4)
def opening(p,x0,x1,g,y1,deep,st,what,seed):
    """A hole in the ground floor with something at the back of it: a garage door, a front door up its steps, or a shop window. g: the pavement."""
    c=st.get('base',st['wall']); kd=st.get('basekind',st['kind']); w=x1-x0; p.right(x0,-deep,0,g-.6,y1,c,kd,.6); p.left(x1,-deep,0,g-.6,y1,c,kd,.6); p.down(x0,x1,-deep,0,y1,c,'trim',.45)
    if what=='garage':
        p.up(x0,x1,-deep,.02,g,(.30,.30,.29),'stone',.6); p.face(x0,x1,g,y1,-deep,st['garage'],'garage',(.75,.55),uv0=(0,0),own=w)
    elif what=='entry':
        n=st.get('steps',4); r=.17; t=min(deep/(n+1),.30); p.up(x0,x1,-deep,.0,g+.02,(.32,.31,.30),'stone',.6)
        for i in range(n): z=-t*(i+.4); p.box(x0,x1,g+r*i,g+r*(i+1),-deep,z,(.42,.40,.38),'stone','u',.75)
        f=g+r*n; dw=min(1.0,w-.2); m=(x0+x1)/2; p.face(x0,x1,f,y1,-deep,st['wall'],'stucco',(.55,.4)); p.face(m-dw/2,m+dw/2,f,min(f+2.1,y1-.1),-deep+.05,st['door'],'door',(.7,.55),uv0=(0,0)); 
        if y1-f>2.5: p.face(m-dw/2,m+dw/2,f+2.16,min(y1-.12,f+2.6),-deep+.04,(dw/6,.07,.06),'glass',own=seed,uv0=(0,0))
    else:
        p.up(x0,x1,-deep,.02,g+.45,st['trim'],'trim',.8); p.face(x0,x1,g-.6,g+.45,0,st.get('bulk',tint(st['trim'],.35)),'trim',(.8,.9)); p.face(x0,x1,g+.45,y1,-deep,(min(w/6,1),min((y1-g-.45)/6,1),(6+.5)/8),'glass',(.9,.6),own=seed,uv0=(0,0)); n=max(1,round(w/1.3))
        for i in range(n+1): x=x0+w*i/n; p.box(max(x-.035,x0),min(x+.035,x1),g+.45,y1,-deep,-deep+.07,st['trim'],'trim','lr',.8)
        p.face(x0,x1,y1-.62,y1-.56,-deep+.06,st['trim'],'trim',(.7,.7)); c=st['awning'](seed); u=(seed*7.7)%1
        if u<.45 and not st.get('roofed'): q=1.0; a_=p.at; p.quad([a_(x0-.1,q,y1-.62),a_(x1+.1,q,y1-.62),a_(x1+.1,.02,y1+.12),a_(x0-.1,.02,y1+.12)],c,'awning',own=float(u<.25)); p.quad([a_(x1+.1,q,y1-.62),a_(x0-.1,q,y1-.62),a_(x0-.1,.02,y1+.10),a_(x1+.1,.02,y1+.10)],tint(c,.5),'awning',shade=[.6]*4); p.face(x0-.1,x1+.1,y1-.82,y1-.62,q,c,'awning',own=float(u<.25)); p.quad([a_(x0-.1,.02,y1-.62),a_(x0-.1,q,y1-.62),a_(x0-.1,.02,y1+.12),a_(x0-.1,.02,y1+.12)],c,'awning'); p.quad([a_(x1+.1,q,y1-.62),a_(x1+.1,.02,y1-.62),a_(x1+.1,.02,y1+.12),a_(x1+.1,.02,y1+.12)],c,'awning')
        if st.get('signs') and u<.75: v_=st.get('roofed'); h=.40 if v_ else .62; wd=min(w,h*4); m=(x0+x1)/2; i=int(seed*997)%16; e=st['signs']; y=v_[1]-.36 if v_ else y1+.16; z=v_[0]+.05 if v_ else .08; None if v_ else p.box(m-wd/2-.03,m+wd/2+.03,y-.03,y+h+.03,0,.07,(.03,.03,.03),'trim','lrud'); a_,b_=(i%2)*.5,(i//2)/8; e.quad([p.at(m-wd/2,z,y),p.at(m+wd/2,z,y),p.at(m+wd/2,z,y+h),p.at(m-wd/2,z,y+h)],[(a_+.002,b_+.123),(a_+.498,b_+.123),(a_+.498,b_+.002),(a_+.002,b_+.002)])
def frame(p,x0,x1,g,y1,st,arch=False,wide=.16):
    c=st['trim']; p.box(x0-wide,x0,g-.5,y1,0,.09,c,'trim','lr'); p.box(x1,x1+wide,g-.5,y1,0,.09,c,'trim','lr'); p.box(x0-wide*1.3,x1+wide*1.3,y1,y1+.24,0,.15,c,'trim','lrud')
    if arch: p.box(x0-wide*1.7,x1+wide*1.7,y1+.24,y1+.34,0,.28,c,'trim','lrud')
def escape(p,x,w,ys,st):
    """A fire escape: a balcony of iron at every floor and ladders between them."""
    c=st.get('iron',(.05,.05,.05)); D=.95; p=p.fine
    for i,y in enumerate(ys):
        p.box(x-w/2,x+w/2,y-.05,y,0,D,c,'iron','lrud',.8)
        for yy in (y+.5,y+.95): p.box(x-w/2,x+w/2,yy,yy+.035,D-.03,D,c,'iron','u'); [p.quad([p.at(xx-.015,0,yy),p.at(xx-.015,D,yy),p.at(xx-.015,D,yy+.035),p.at(xx-.015,0,yy+.035)] if s else [p.at(xx+.015,D,yy),p.at(xx+.015,0,yy),p.at(xx+.015,0,yy+.035),p.at(xx+.015,D,yy+.035)],c,'iron') for xx in (x-w/2,x+w/2) for s in (0,1)]
        n=int(w/.42)
        for j in range(n+1): xx=x-w/2+w*j/n; p.face(xx-.014,xx+.014,y,y+.95,D,c,'iron')
        if i+1<len(ys):
            h=ys[i+1]-y
            for sx in (-.22,.22): p.quad([p.at(x-w*.32+sx-.03,D*.62,y),p.at(x-w*.32+sx+.03,D*.62,y),p.at(x+w*.12+sx+.03,D*.62,y+h),p.at(x+w*.12+sx-.03,D*.62,y+h)],c,'iron')
            for j in range(1,int(h/.32)): t=j*.32/h; xx=x-w*.32+w*.44*t; p.face(xx-.22,xx+.22,y+h*t,y+h*t+.03,D*.62,c,'iron')
def style(rg,lk,hexed,hues):
    """What a house looks like: what the photo says, and for the rest what is common in its street."""
    st={}; pick=lambda q: q[int(rg.integers(len(q)))]; auto=lk.get('auto',False)
    st['wall']=tint(hexed(lk['colour']),.84) if 'colour' in lk else tuple(A(pick(hues))*rg.uniform(.92,1.04)); st['trim']=hexed(lk['trim']) if 'trim' in lk else pick([(.66,.65,.61),(.62,.60,.54),(.66,.65,.61),(.60,.60,.58),tint(st['wall'],1.35)]); st['sash']=hexed(lk['sashes']) if 'sashes' in lk else pick([(.66,.65,.62)]*3+[(.10,.10,.10),(.16,.09,.06)]) if 'trim' not in lk else tint(st['trim'],1.)
    w=lk.get('wall','plaster'); st['kind']='brick' if w=='brick' else 'boards' if w in('painted','boards') or auto and rg.random()<.4 else 'stucco'
    base=lk.get('base',pick(['same','same','brick','dark','trim']) if auto else 'same'); st['base'],st['basekind']={'same':(st['wall'],st['kind']),'brick':((.30,.13,.085),'brick'),'dark':(tint(st['wall'],.45),'stucco'),'trim':(tint(st['trim'],.85),'stucco')}[base] if base in('same','brick','dark','trim') else (hexed(base),'stucco')
    st['garage']=hexed(lk['door']) if isinstance(lk.get('door'),str) else pick([(.55,.54,.51),(.20,.12,.075),(.60,.59,.56),(.14,.16,.17),tint(st['wall'],.6),(.17,.08,.05)]); st['door']=pick([(.16,.07,.04),(.06,.09,.12),(.26,.05,.04),(.05,.09,.06),(.05,.05,.05)]); st['roof']=hexed(lk['roof']) if 'roof' in lk else (.34,.15,.09)
    st['beam']=hexed(lk.get('beams','#27375a')); st['panes']={'plain':0,'small':1,'top':2}.get(lk.get('panes'),0 if lk.get('top') in('flat','parapet') else int(rg.choice([0,0,0,2,1]))) if 'panes' in lk or auto else 0; st['panel']=rg.random()<.5; st.update({'fascia':hexed(lk['fascia'])} if 'fascia' in lk else {}); st['awning']=lambda s: [(.20,.035,.03),(.03,.11,.07),(.03,.06,.15),(.30,.20,.05),(.12,.12,.12)][int(s*53)%5]; st['steps']=int(rg.integers(2,6)); return st
def front(k,a,b,d,o,low,top,ground,lk,st,rg,seed,room=9.):
    """The whole street front from a to b. low: where the wall starts, under the pavement; top: its upper edge; ground(x): the pavement there; room: how far something may stand out."""
    w=float(np.hypot(*(b-a))); p=Pen(k,a,d,o); G=[ground(x) for x in np.linspace(.3,w-.3,7)]; gm,gx=min(G),max(G); shop=lk.get('ground')=='shop'; st['roofed']=room_y(lk,room,0); hi=top-gm; kind=lk.get('top') or ('tile' if 'roof' in lk else None)
    n=lk.get('floors') or max(1,int(round((hi-(3.6 if shop else 2.9))/3.15))+1); y1=gx+(3.75 if shop else 2.35); y1=max(y1,gm+2.55)
    if n>1: y1=min(y1,top-2.7*(n-1)*.93) if top-2.7*(n-1)*.93>gx+2.0 else y1
    if st['roofed']: st['roofed']=room_y(lk,room,(y1 if shop else gx+3.1)-.15)
    if top-y1<2.5: n=1
    n=max(1,min(n,1+int((top-y1)/2.5))); 
    if n>1 and (top-y1)/(n-1)>3.7: n=1+int(round((top-y1)/3.3))
    auto=lk.get('auto',False); kind=kind or (rg.choice(['cornice','cornice','cornice','tile','parapet','flat']) if auto else 'flat'); crown=.55 if kind in('cornice','parapet') else .25; fh=(top-crown-y1)/max(n-1,1) if n>1 else 0
    base,bk=st['base'],st['basekind']
    # the ground floor, with its openings
    ops=[]; m=.45
    if n==1: y1=min(y1,top-.4)
    if shop:
        e=1.15 if w>6 else 0; q=max(1,round((w-e-1)/3.6)); s=(w-e-.5)/q; side=rg.random()<.5; x=.25+(e if side else 0); ops=[(x+i*s+.18,x+(i+1)*s-.18,'shop') for i in range(q)]+([(.3,.3+e,'entry')] if side else [(w-.3-e,w-.3,'entry')])*(e>0)
    else:
        ng=lk.get('garage',(1 if w<9.5 else 2 if w<16 else 3) if auto else 1); ne=int(lk.get('entry',1)); gw=2.55; need=ng*gw+ne*1.35+(ng+ne+1)*.35
        while need>w and (ng or ne):
            if ng>1 or ne==0: ng-=1
            elif w<2.2: ng=ne=0
            elif need-.75<=w: gw=2.0; need=ng*gw+ne*1.35+(ng+ne+1)*.3; ne=ne if need<=w else 0; break
            else: ne=0
            need=ng*gw+ne*1.35+(ng+ne+1)*.35
        its=['garage']*ng; its.insert(len(its)//2 if ng>1 else int(rg.random()<.5)*len(its),'entry') if ne else 0; free_=w-ng*gw-ne*1.35; gap=free_/(len(its)+1); x=gap
        for t in its: ww=gw if t=='garage' else 1.35; ops.append((x,x+ww,t)); x+=ww+gap
    ops.sort(); x=0.; holes=[]
    for x0,x1,t in ops:
        g=ground((x0+x1)/2)+(.10 if t!='entry' else .05); yt=min(y1-.18,g+(2.15 if t=='garage' else 2.95 if t=='shop' else 3.2)); 
        if yt-g<1.5: continue
        holes.append((x0,x1,g,yt,t))
    for x0,x1,g,yt,t in holes+[(w,w,0,0,'')]:
        if x0-x>.01: p.face(x,x0,low,y1,0,base,bk,(.75,1.))
        if t: p.face(x0,x1,low,g+(0 if t!='shop' else 0),0,base,bk,(.7,.7)); p.face(x0,x1,yt,y1,0,base,bk); opening(p,x0,x1,g,yt,{'garage':.45,'entry':1.35,'shop':.28}[t],st,t,(seed+x0)%1); 
        if t=='entry' or t and st['trim'] and not shop and st.get('panel'): frame(p,x0,x1,g,yt,st,t=='entry',.12)
        x=x1
    if not shop:
        q=max(1,int(w/2.3))
        for i in range(q):
            x=w*(i+.5)/q; g=ground(x)
            if any(u-.75<x<v+.75 and yt>y1-2.1 for u,v,_,yt,_ in holes): continue
            y=y1-1.75
            while y-g>(1.1 if y<y1-2 else .9): window(p,x,y,.95 if w/q>1.5 else .7,1.15,st,(seed+x*.7+y)%1,full=False); y-=2.75
    pipes(p,w,low,top,st,rg)
    if n==1: p.face(0,w,y1,top,0,st['wall'],st['kind'])
    else:
        p.face(0,w,y1,top,0,st['wall'],st['kind'],(1.,.82)); p.run(0,w,[(0,y1-.10),(.09,y1-.08),(.09,y1+.06),(.13,y1+.10),(.13,y1+.16),(0,y1+.19)],st['trim'])
        ws=[(y1+fh*f+min(.85,fh*.28),min(1.65,fh*.54)) for f in range(n-1)]; ybay=top-(.95 if kind=='cornice' else .30)
        nb=lk.get('bays'); shape=lk.get('shape') or ('square' if lk.get('square') else None) or (rg.choice(['angled','angled','square']) if auto else 'angled')
        if nb is None: nb=(1 if w<8.6 else 2 if w<13.5 else int(w//5.2)) if rg.random()<.86 else 0
        bw=float(np.clip(w/max(nb,1)*.52,2.3,3.3 if shape!='square' else 4.2)); 
        if room<1.5 or w<3.6: nb=0
        while nb and nb*(bw+.35)>w: nb-=1
        fire=lk.get('escape',auto and n>=3 and w>7 and rg.random()<.45); xs=[]; taken=[]
        if nb==1: xs=[w/2 if w-bw<2.6 else (w-bw/2-.35 if rg.random()<.5 else bw/2+.35)]
        elif nb: mg=min(.45+bw/2,w/nb/2); xs=list(np.linspace(mg,w-mg,nb))
        for x in xs: bay(p,x,bw,y1-.05 if not shop else y1+.12,ybay+.22,ws,st,(seed+x)%1,shape,min(.95,room-.6)); taken.append((x-bw/2,x+bw/2))
        taken=sorted(taken); gaps=[]; x=0.
        for u,v in taken+[(w,w)]:
            if u-x>1.15: gaps.append((x,u))
            x=v
        wide=lk.get('wide',lk.get('panes')=='wide' or kind=='flat' and nb==0 and rg.random()<.6)
        for u,v in gaps:
            L=v-u; q=max(1,int(L/(3.3 if wide else 2.05))); ww=min(L/q-.55,2.5 if wide else 1.05)
            if ww<.5: continue
            for i in range(q):
                for f,(s,h) in enumerate(ws): window(p,u+L*(i+.5)/q,s,ww,h,st,(seed*3.1+i*.37+f*.61+u)%1)
        if fire and gaps: u,v=max(gaps,key=lambda z:z[1]-z[0]); L=v-u; (escape(p,(u+v)/2,min(L-.1,3.4),[y1+fh*f+.45 for f in range(n-1)],st) if L>2.2 else None)
        if lk.get('balcony') and gaps:
            u,v=max(gaps,key=lambda z:z[1]-z[0]); [p.box((u+v)/2-1.1,(u+v)/2+1.1,s-.34,s-.26,0,.8,st['trim'],'trim','lrud') for s,h in ws]
    if st['roofed']: verandah(p,w,ground,(y1 if shop else gx+3.1)-.15,room,st,lk['verandah'],seed)
    if 'beams' in lk and n>1:      # Timber on the walls, between the windows and at every floor
        c=st['beam']; q=max(2,round(w/1.7)); ys=[y1+.1]+[y1+fh*f for f in range(1,n-1)]+[top-.2]
        for y in ys: p.box(0,w,y-.10,y+.10,0,.07,c,'trim','ud')
        for y,z in zip(ys[:-1],ys[1:]):
            for i in range(q+1): x=min(max(w*i/q,.08),w-.08); p.box(x-.08,x+.08,y,z,0,.06,c,'trim','lr')
            for i in (0,q-1): u,v=w*i/q+.1,w*(i+1)/q-.1; f=lambda x0,x1: p.quad([p.at(x0-.09,.05,y),p.at(x0+.09,.05,y),p.at(x1+.09,.05,z),p.at(x1-.09,.05,z)],c,'trim'); f(u,v); f(v,u)
    if kind=='cornice': cornice(p,-.02,w+.02,top+.42,st,1. if hi>7.5 else .8)
    elif kind=='tile': eaves(p,0,w,top-.02,st,lk.get('tiles',1.4))
    elif kind=='parapet':
        p.run(0,w,[(0,top-.45),(.10,top-.42),(.16,top-.26),(.16,top-.18),(0,top-.14)],st['trim']); s=w*.5; q=[(0,.55),(w*.22,.55),(w*.28,.85),(w*.40,1.0),(w*.5,1.12),(w*.60,1.0),(w*.72,.85),(w*.78,.55),(w,.55)]
        for (u,h0),(v,h1) in zip(q[:-1],q[1:]): f=[p.at(u,0,top),p.at(v,0,top),p.at(v,0,top+h1),p.at(u,0,top+h0)]; p.quad(f,st['wall'],st['kind'],[(u,0),(v,0),(v,h1),(u,h0)]); p.quad([p.at(u,.07,top+h0-.06),p.at(v,.07,top+h1-.06),p.at(v,.07,top+h1+.05),p.at(u,.07,top+h0+.05)],st['trim'],'trim'); p.quad([p.at(u,.07,top+h0+.05),p.at(v,.07,top+h1+.05),p.at(v,-.22,top+h1+.05),p.at(u,-.22,top+h0+.05)],st['trim'],'trim'); z=[p.at(v,-.2,top),p.at(u,-.2,top),p.at(u,-.2,top+h0),p.at(v,-.2,top+h1)]; p.quad(z,st['wall'],st['kind'],shade=[.8]*4)
    else: p.run(-.01,w+.01,[(0,top-.02),(.10,top),(.10,top+.42),(-.22,top+.44),(-.22,top-.2)],st['trim'])
def pipes(p,w,low,top,st,rg,many=False):
    """Drainpipes from the roof to the ground, and now and then a box of meters."""
    e=p.fine; c=tint(st['wall'],.80) if rg.random()<.6 else st['trim']; q=[.16] if rg.random()<.5 else [w-.16]
    if many: q+=[w*rg.uniform(.35,.65)]
    for x in q: e.box(x-.055,x+.055,low,top-.05,0,.11,c,'trim','lr',.95); [e.box(x-.08,x+.08,y,y+.06,0,.13,tint(c,.8),'trim','lrud') for y in np.arange(low+3,top-1,5.)]
def room_y(lk,room,y):
    """Where the edge of a verandah hangs: how far out and how high, or nothing without one."""
    D=float(min(room-.6,3.2)); return (D,y-(.55 if lk['verandah']=='posts' else .12)) if lk.get('verandah') and D>=1.2 else None
def verandah(p,w,ground,y,room,st,how='posts',seed=0.):
    """A roof over the pavement, as in front of old shops in Australia: on iron posts at the kerb, or hung from rods. y: where it meets the wall. room: how far out it may come."""
    F=[(.10,.16,.12),(.24,.05,.04),(.07,.10,.17),(.50,.47,.40),(.16,.13,.10)]; st.setdefault('fascia',F[int(seed*97.)%5])
    D=float(min(room-.6,3.2)); c=st['trim']; f=p.fine; low=y-.55 if how=='posts' else y-.12
    if D<1.2: return
    p.quad([p.at(0,D,low),p.at(w,D,low),p.at(w,.02,y+.1),p.at(0,.02,y+.1)],(.36,.37,.37),'boards',[(0,0),(0,w),(D,w),(D,0)]); p.quad([p.at(0,.02,y-.02),p.at(w,.02,y-.02),p.at(w,D,low-.05),p.at(0,D,low-.05)],tint(c,.8),'trim',shade=[.4,.4,.6,.6])
    p.box(0,w,low-.38,low+.06,D-.04,D+.04,st['fascia'],'trim','lrud'); p.box(-.02,w+.02,low+.02,low+.08,D-.05,D+.08,c,'trim','lrud')
    n=max(1,round(w/3.1))
    if how=='posts':
        for i in range(n+1):
            x=min(max(w*i/n,.08),w-.08); g=ground(x)-.05; p.box(x-.05,x+.05,g,low-.36,D-.12,D-.02,st.get('iron',(.05,.09,.075)),'iron','lr'); f.box(x-.09,x+.09,g,g+.55,D-.16,D+.02,st.get('iron',(.05,.09,.075)),'iron','lru')
            if i<n: a,b=x+.05,w*(i+1)/n-.05; [f.quad([f.at(u,D-.07,low-.38),f.at(u+s_*.02,D-.07,low-.95),f.at(u+s_*.02,D-.07,low-.95),f.at(u+s_*.55,D-.07,low-.38)] if s_<0 else [f.at(u,D-.07,low-.95),f.at(u+.02,D-.07,low-.95),f.at(u+.55,D-.07,low-.38),f.at(u,D-.07,low-.38)],st.get('iron',(.05,.09,.075)),'iron') for u,s_ in ((a,1),(b,-1))]
    else:
        for i in range(n+1): x=min(max(w*i/n,.15),w-.15); f.quad([f.at(x-.02,D-.1,low+.05),f.at(x+.02,D-.1,low+.05),f.at(x+.02,.02,y+1.9),f.at(x-.02,.02,y+1.9)],(.06,.06,.06),'iron'); f.quad([f.at(x+.02,D-.1,low+.05),f.at(x-.02,D-.1,low+.05),f.at(x-.02,.02,y+1.9),f.at(x+.02,.02,y+1.9)],(.06,.06,.06),'iron')
def office(k,a,b,d,o,low,top,ground,lk,st,rg,seed,room=9.):
    """A tall front of stone or brick from about 1890 to 1960: shops below, piers from the first floor to the cornice, windows deep between them."""
    if lk.get('cut'): return loft(k,a,b,d,o,low,top,ground,lk,st,rg,seed,room)
    w=float(np.hypot(*(b-a))); p=Pen(k,a,d,o); G=[ground(x) for x in np.linspace(.3,w-.3,7)]; gx=max(G); wall,trim,kd=st['wall'],st['trim'],st['kind']; stone='stucco'; c2=lk.get('stone') and st['trim'] or tint(trim,.9)
    y1=min(gx+4.6,top-3); n=lk.get('floors') or max(1,round((top-1.2-y1)/3.7)); fh=(top-1.2-y1)/n; m=max(1,round(w/float(lk.get('bay',3.3)))); s=w/m; pw=min(.95,s*.28); art=lk.get('age','old'); st['roofed']=room_y(lk,room,0)
    x=0.
    if st['roofed']: st['roofed']=room_y(lk,room,min(gx+3.75,y1-.4))
    for i in range(m):      # Shops and the door
        x0,x1=s*i+pw/2+.05,s*(i+1)-pw/2-.05; g=ground((x0+x1)/2)+.08; what='entry' if i==m//2 and m>2 else 'shop'; yt=y1-.75; p.face(x,x0,low,y1,0,c2,stone,(.75,1.)); p.face(x0,x1,low,g,0,c2,stone,(.7,.7)); p.face(x0,x1,yt,y1,0,c2,stone); opening(p,x0,x1,g,yt,.45 if what=='shop' else 1.3,{**st,'steps':1,'base':c2,'basekind':stone},what,(seed+x0*.37)%1); x=x1
    p.face(x,w,low,y1,0,c2,stone,(.75,1.)); p.run(0,w,[(0,y1-.12),(.22,y1-.05),(.22,y1+.14),(0,y1+.22)],c2)
    p.face(0,w,y1,top,-.38 if art!='plain' else -.22,wall,kd,(.85,.80)); z=-.38 if art!='plain' else -.22; ends=[(0,pw/2)]+[(s*i-pw/2,s*i+pw/2) for i in range(1,m)]+[(w-pw/2,w)]
    for u,v in ends: p.face(u,v,y1,top-1.2,0,wall,kd,(1.,.9)); p.left(u,z,0,y1,top-1.2,wall,kd,.75); p.right(v,z,0,y1,top-1.2,wall,kd,.75)
    p.face(0,w,top-1.2,top,0,wall,kd); p.down(0,w,z,0,top-1.2,wall,'trim',.45)
    for f in range(n):
        y=y1+fh*f; band=f in(1,n-1) and art=='old'
        for i in range(m):
            u,v=s*i+pw/2,s*(i+1)-pw/2; ww=v-u-.16; q=2 if ww>1.7 else 1; last=f==n-1 and art=='old'
            p.face(u,v,y+.22,y+.95,z+.12,tint(wall,.86) if art!='deco' else c2,kd if art!='deco' else 'trim'); p.up(u,v,z,z+.12,y+.95,c2,'trim')
            for j in range(q): g0=u+.08+ww*j/q+.05; g1=u+.08+ww*(j+1)/q-.05; p.face(g0,g1,y+1.0,y+fh-.32,z+.02,(min((g1-g0)/6,1),min((fh-1.32)/6,1),((1 if art=='plain' and seed<.3 else 0)+.5)/8),'glass',(.85,.6),own=(seed+i*.37+j*.19+f*.61)%1,uv0=(0,0)); p.face(g0,g1,y+fh*.56,y+fh*.56+.06,z+.05,st['sash'],'trim')
            if q>1: p.box((u+v)/2-.05,(u+v)/2+.05,y+.95,y+fh-.3,z,z+.10,st['sash'],'trim','lr')
            if last:      # A flat arch with a keystone over the top windows
                p.fine.box((u+v)/2-.16,(u+v)/2+.16,y+fh-.42,y+fh+.08,z,.10,c2,'trim','lrd')
        if band: p.run(0,w,[(0,y-.10),(.18,y-.04),(.18,y+.10),(0,y+.16)],c2)
    if art=='old': cornice(p,-.02,w+.02,top+.55,{**st,'trim':c2},1.5)
    elif art=='deco':
        for u,v in ends[1:-1]: p.box(u+.12,v-.12,top-1.2,top+.9,-.1,.12,c2,'trim','lru')
        p.run(0,w,[(0,top-.1),(.08,top),(.08,top+.45),(-.25,top+.47),(-.25,top-.2)],c2)
    else: p.run(0,w,[(0,top-.1),(.16,top),(.16,top+.35),(-.25,top+.37),(-.25,top-.2)],c2)
    if st['roofed']: verandah(p,w,ground,min(gx+3.75,y1-.4),room,st,lk['verandah'],seed)
CUTS=dict(punched=(2.9,1.25,.56,1,0.),pairs=(4.5,1.25,.56,2,.42),wide=(5.2,4.3,.66,3,0.),bays=(3.5,1.35,.58,1,0.))      # From pier to pier, how wide a window is, its share of the floor, how many, and the wall between them
def loft(k,a,b,d,o,low,top,ground,lk,st,rg,seed,room=9.):
    """A tall front from about 1885 to 1930, as they stand side by side in Chicago. cut: punched, single windows in a stone wall; pairs, two and two; wide, one broad window from pier to pier; bays, curved out in every second row, with arches at the top.
    foot: shops, arches, or columns, a ground floor twice as high between flat columns."""
    from stone import flat,hole,rim,glass,arch
    import shapely
    w=float(np.hypot(*(b-a))); p=Pen(k,a,d,o); gx=max(ground(x) for x in np.linspace(.3,w-.3,7)); wall,kd=st['wall'],st['kind']; c2=st['trim']; cut=lk['cut']; ft=lk.get('foot','shops'); tall=top-gx; base=c2 if kd=='brick' else tint(wall,.94)
    if w<6 or tall<14: ft='shops' if w>3 else 'none'
    y1=min(gx+{'arches':6.6,'columns':10.4,'shops':4.7,'none':4.7}[ft],top-3.); rows='courses' if kd!='brick' or ft!='shops' else 'stucco'; st2={**st,'steps':1,'base':base,'basekind':'stucco'}
    # --- the ground floor
    if ft=='shops':
        m=max(1,round(w/5.)); s=w/m; pw=min(1.,s*.24); x=0.
        for i in range(m):
            x0,x1=s*i+pw/2,s*(i+1)-pw/2; g=ground((x0+x1)/2)+.08; yt=y1-.8; what='entry' if i==m//2 and m>2 else 'shop'; p.face(x,x0,low,y1,0,base,'stucco',(.75,1.)); p.face(x0,x1,low,g,0,base,'stucco',(.7,.7)); p.face(x0,x1,yt,y1,0,base,'stucco'); opening(p,x0,x1,g,yt,.45 if what=='shop' else 1.3,st2,what,(seed+x0*.37)%1); x=x1
        p.face(x,w,low,y1,0,base,'stucco',(.75,1.))
    elif ft=='none': p.face(0,w,low,y1,0,base,rows)
    else:
        m=max(1,round(w/(4.7 if ft=='arches' else 4.4))); s=w/m; ww=s*(.64 if ft=='arches' else .56); H=[hole(s*(i+.5),gx+.45,ww,y1-gx-.95-ww/2-.45,True,8) if ft=='arches' else hole(s*(i+.5),gx+.6,ww,y1-gx-2.6) for i in range(m)]
        flat(p,shapely.box(0,low,w,y1).difference(shapely.union_all(H)),0,base,rows)
        for i,q in enumerate(H):
            rim(p,q.exterior.coords[:-1],-.5,0,base,'stucco'); glass(p,q,-.5,0,(seed+i*.37)%1,(2,2 if ft=='arches' else 0),(.03,.032,.035),.07)
            if ft=='arches': arch(p,s*(i+.5),q.bounds[3]-ww/2,ww/2,ww/2+.38,0,.14,c2,n=8)
            else:
                p.box(s*(i+.5)-ww/2,s*(i+.5)+ww/2,gx+4.7,gx+5.9,-.5,-.3,(.035,.037,.04),'iron','ud'); u=s*i
                p.box(max(u-s*.11,0),u+s*.11,gx,y1-1.4,0,.26,c2,'stucco','lr'); p.box(max(u-s*.14,0),u+s*.14,y1-1.4,y1-.95,0,.38,c2,'trim')
    p.run(0,w,[(0,y1-.5),(.16,y1-.42),(.16,y1-.1),(.38,y1),(.38,y1+.24),(0,y1+.36)],c2)
    # --- the floors above
    n=lk.get('floors') or max(1,round((top-1.3-y1)/3.75)); n=max(1,min(n,int((top-1.3-y1)/2.9))); fh=(top-1.3-y1)/n; s0,ww,sh,q,gap=CUTS[cut]; m=max(1,round(w/s0)); s=w/m; ww=min(ww*s/s0 if cut=='wide' else ww,s-.5); z=-.30; head=2 if cut=='bays' and n>6 and top-gx>30 else 0; ye=top-1.3-head*fh; U=[]
    for i in range(m):
        t=(q if cut!='wide' else 1); tot=t*ww+(t-1)*gap; tot=min(tot,s-.3); e=(tot-(t-1)*gap)/t; U+=[(s*(i+.5)-tot/2+j*(e+gap),s*(i+.5)-tot/2+j*(e+gap)+e,i) for j in range(t)]
    x=0.; spc=c2 if cut=='wide' else wall; spk='trim' if cut=='wide' else kd; spz=-.12 if cut=='wide' else 0.; out_=[i%2==1 and 0<i<m-1 for i in range(m)] if cut=='bays' and room>1.2 else [False]*m; bot=.24 if cut!='wide' else .19
    for u,v,i in U: p.face(x,u,y1,ye,0,wall,kd,(.95,.95)); x=v; p.left(u,z,0,y1,ye,wall,kd,.6); p.right(v,z,0,y1,ye,wall,kd,.6)
    p.face(x,w,y1,ye,0,wall,kd,(.95,.95))
    for u,v,i in U:
        yy=y1
        for f in range(n-head):
            y=y1+fh*f; ya,yb=y+fh*bot,y+fh*(bot+sh); p.face(u,v,yy,ya,spz,spc,spk,(.92,.92)); p.fine.box(u-.10,v+.10,ya-.16,ya,min(spz,0),.10,c2,'trim','ud'); yy=yb; own=(seed+u*.37+f*.61)%1
            p.face(u,v,ya,yb,z,(min((v-u)/6,1),min((yb-ya)/6,1),.5/8),'glass',(.95,.55),own=own,uv0=(0,0))
            if cut=='wide': [p.box(u+(v-u)*r-.07,u+(v-u)*r+.07,ya,yb,z,z+.12,c2,'trim','lr') for r in (.24,.76)]; e_=((u,u+(v-u)*.24),(u+(v-u)*.76,v))
            else: e_=((u,v),)
            for g0,g1 in e_: p.fine.face(g0,g1,(ya+yb)/2-.04,(ya+yb)/2+.04,z+.05,st['sash'],'trim')
        p.face(u,v,yy,ye,spz,spc,spk,(.92,.92))
    for i in range(m):      # Windows that stand out, one over the other
        if not out_[i] or n-head<4: continue
        x=s*(i+.5); r=min(s*.86,3.1)/2; f0,f1=1,n-head-1; A_,B_=y1+fh*f0-.2,y1+fh*f1; Dp=.8; side=r*.42; P=[(x-r,0),(x-r+side,Dp),(x+r-side,Dp),(x+r,0)]
        for (u0,z0),(u1,z1) in zip(P[:-1],P[1:]):
            L=float(np.hypot(u1-u0,z1-z0)); dd=(p.d*(u1-u0)+p.o*(z1-z0))/L; r_=Pen(k,p.a+p.d*u0+p.o*z0,dd,A([dd[1],-dd[0]])); r_.face(0,L,A_,B_,0,wall,kd)
            for f in range(f0,f1): y=y1+fh*f; r_.face(.14,L-.14,y+fh*.26,y+fh*.82,.02,(min(L/6,1),fh*.56/6,.5/8),'glass',(.95,.6),own=(seed+f*.61+u0*.3)%1,uv0=(0,0)); r_.fine.box(0,L,y+fh*.84,y+fh*.93,0,.07,c2,'trim','ud'); [r_.fine.face(q_-.05,q_+.05,y+fh*.26,y+fh*.82,.05,c2,'trim') for q_ in ((L/2,) if L>1.2 else ())]; r_.fine.face(.14,L-.14,y+fh*.60,y+fh*.60+.07,.05,c2,'trim')
        for y,up in ((B_,1),(A_,0)): Q=[p.at(*v[:1],v[1],y) for v in P]; p.quad(Q if up else Q[::-1],c2,'trim')
    if head:      # Arches over the last two floors
        H=[hole(s*(i+.5),ye+.75,s*.56,head*fh-1.5-s*.28,True,8) for i in range(m)]; flat(p,shapely.box(0,ye,w,top-1.3).difference(shapely.union_all(H)),0,wall,kd)
        for i,q_ in enumerate(H): rim(p,q_.exterior.coords[:-1],-.45,0,c2,'trim'); glass(p,q_,-.45,0,(seed+i*.31)%1,(2,2),c2,.12); arch(p,s*(i+.5),q_.bounds[3]-s*.28,s*.28,s*.28+.22,0,.12,c2,n=8)
        p.run(0,w,[(0,ye-.1),(.22,ye),(.22,ye+.3),(0,ye+.42)],c2)
    for f in ([1] if n<5 else [1,n-head-1] if cut!='wide' else []): y=y1+fh*f; p.run(0,w,[(0,y-.10),(.18,y-.04),(.18,y+.12),(0,y+.18)],c2) if not any(out_) else None
    p.face(0,w,top-1.3,top,0,wall,kd); big={'old':1.5,'deco':.7,'plain':.6}[lk.get('age','old')]; cornice(p,-.02,w+.02,top+.4,{**st,'trim':c2},big,lk.get('age','old')=='old')
def town(k,a,b,d,o,low,top,ground,lk,st,rg,seed,room=9.):
    """A house of the old South from about 1820 to 1880: a low ground floor half under the street, stairs up to the front door, windows in even rows with shutters, a cornice."""
    w=float(np.hypot(*(b-a))); p=Pen(k,a,d,o); G=[ground(x) for x in np.linspace(.3,w-.3,7)]; g0=max(G); wall,kd,trim=st['wall'],st['kind'],st['trim']; hi=top-g0; up=1.65 if hi>7.5 and w>3.5 else .45; y0=g0+up; n=max(1,int(round((top-.95-y0)/3.7))); fh=(top-.95-y0)/n; m=max(1,int(round(w/2.95))); s=w/m
    BL=[(.030,.060,.045),(.035,.036,.040),(.095,.060,.045),(.055,.075,.095),(.20,.19,.17)]; bl=BL[int(rg.integers(len(BL)))]; shut=rg.random()<.62 and s>2.1; base=tint(wall,.72) if rg.random()<.6 else wall; quoin=kd!='brick' and rg.random()<.35; hood=rg.random()<.5; lintel=trim if rg.random()<.7 else tint(wall,.7)
    p.face(0,w,low,y0-.12,0,base,kd if kd=='brick' else 'courses',(.72,.95)); p.face(0,w,y0-.12,top,0,wall,kd,(1.,.85)); p.run(0,w,[(0,y0-.24),(.07,y0-.22),(.07,y0-.04),(0,y0)],lintel)
    if rg.random()<.45 and n>1: p.run(0,w,[(0,y0+fh-.10),(.05,y0+fh-.08),(.05,y0+fh+.10),(0,y0+fh+.12)],lintel)
    hs=max(1,int(round(w/13.))); q=m/hs; doors=set(min(m-1,int((i+(.5 if q>3.5 else .12 if rg.random()<.5 else .88))*q)) for i in range(hs)) if w>3.4 else set(); st2={**st,'panes':1,'trim':lintel}
    for i in range(m):
        x=s*(i+.5); ww=min(1.08,s-.9 if shut else s-.7)
        if ww<.45: continue
        for f in range(n):
            if f==0 and i in doors: continue
            y=y0+fh*f+(.62 if f else .55); h=min(fh*(.58 if f else .62),2.25 if f==0 else 1.95); window(p,x,y,ww,h,st2,(seed*3.3+i*.37+f*.61)%1,frame=.07,out=.05,full=False)
            if hood: p.box(x-ww/2-.2,x+ww/2+.2,y+h+.14,y+h+.30,0,.17,lintel,'trim','lrud')
            if shut:
                for e in (-1,1): c_=x+e*(ww/2+.36); p.box(c_-.27,c_+.27,y-.02,y+h+.06,0,.07,bl,'boards','lr')
        if up>1 and i not in doors and rg.random()<.8: window(p,x,g0+.28,min(ww,.9),.85,st2,(seed+i*.21)%1,frame=.05,out=.03,full=False)
    for i in doors:
        x=s*(i+.5); dh=min(2.25,fh-.8); D=float(min(room-.45,1.45)); p.face(x-.52,x+.52,y0,y0+dh,.03,st['door'],'door',uv0=(0,0)); p.face(x-.52,x+.52,y0+dh+.05,y0+dh+.42,.035,(1.04/6,.37/6,.07),'glass',own=seed,uv0=(0,0))
        for e in (-1,1): p.box(x+e*.72-.13,x+e*.72+.13,y0,y0+dh+.5,0,.24,trim,'trim','lr')
        p.box(x-1.0,x+1.0,y0+dh+.5,y0+dh+.78,0,.42,trim,'trim','lrud')
        if rg.random()<.5: p.quad([p.at(x-1.05,.40,y0+dh+.78),p.at(x+1.05,.40,y0+dh+.78),p.at(x+.02,.40,y0+dh+1.3),p.at(x-.02,.40,y0+dh+1.3)],trim,'trim')
        if D>1.2 and rg.random()<.5 and fh>3.1:      # A porch: two columns on the landing that carry a small balcony
            from stone import column
            yt=y0+dh+.55
            for e in (-1,1): column(p,x+e*.78,D-.20,y0,yt,.13,trim,8); p.fine.box(x+e*.78-.18,x+e*.78+.18,y0,y0+.12,D-.38,D-.02,trim,'trim','lru')
            p.box(x-1.08,x+1.08,yt,yt+.34,0,D+.06,trim,'trim','lrd'); p.box(x-1.2,x+1.2,yt+.34,yt+.48,0,D+.18,trim,'trim','lrud')
            for e in (-1,1): p.fine.box(x+e*1.08-.07,x+e*1.08+.07,yt+.48,yt+1.2,D-.08,D+.06,trim,'trim','lru')
            p.fine.box(x-1.08,x+1.08,yt+1.12,yt+1.22,D-.06,D+.04,trim,'trim','ud'); [p.fine.face(x+u-.03,x+u+.03,yt+.48,yt+1.12,D,trim,'trim') for u in np.arange(-.9,.95,.2)]
        if D>.95:      # The landing before the door, and stairs down along the wall
            sc=(.36,.33,.29) if rg.random()<.6 else (.25,.15,.115); e=1 if x<w/2 else -1; r=max(2,int(round(up/.185))); ru=.29; end=x+e*(.85+r*ru)
            if end<.1 or end>w-.1: e=-e
            p.box(x-.85,x+.85,ground(x)-.3,y0,0,D,sc,'stone','lru')
            for j in range(r):
                u=x+e*(.85+ru*j); v=u+e*ru; y=y0-up*(j+1)/(r+1); u,v=min(u,v),max(u,v); p.box(u,v,ground(x)-.3,y,0,D,sc,'stone','u'+('r' if e>0 else 'l'))
            c=(.03,.035,.035); f=p.fine; L=ru*r; y1=y0-up*r/(r+1); xa,xb=x+e*.85,x+e*(.85+L)
            A_=[(x-e*.85,y0+.92),(xa,y0+.92),(xb,y1+.92)]
            for (u,yu),(v,yv) in zip(A_[:-1],A_[1:]):
                P_=[p.at(u,D-.04,yu-.05),p.at(v,D-.04,yv-.05),p.at(v,D-.04,yv),p.at(u,D-.04,yu)]; p.quad(P_ if v>u else [P_[1],P_[0],P_[3],P_[2]],c,'iron'); z=max(2,int(abs(v-u)/.22))
                for j in range(z+1): t=j/z; xx=u+(v-u)*t; yy=yu+(yv-yu)*t; f.face(xx-.014,xx+.014,yy-.92,yy,D-.05,c,'iron')
        else: p.box(x-.8,x+.8,ground(x)-.2,min(y0,ground(x)+.4),0,max(D,.3),(.36,.33,.29),'stone','lru')
    if n>1 and room>1.9 and rg.random()<.30:      # An iron balcony on the first floor
        i=sorted(doors)[0] if doors else m//2; xa,xb=max(.2,s*(i+.5)-1.6),min(w-.2,s*(i+.5)+1.6); y=y0+fh+.15; c=(.035,.045,.042); p.box(xa,xb,y-.10,y,0,1.0,c,'iron','lrud'); p.box(xa,xb,y+.93,y+.98,.95,1.0,c,'iron','ud'); z=int((xb-xa)/.16)
        for j in range(z+1): xx=xa+(xb-xa)*j/z; p.fine.face(xx-.014,xx+.014,y,y+.95,.98,c,'iron')
        for xx in (xa+.3,xb-.3): p.quad([p.at(xx-.03,.02,y-.8),p.at(xx+.03,.02,y-.8),p.at(xx+.03,.85,y-.1),p.at(xx-.03,.85,y-.1)],c,'iron')
    if quoin:
        for j in range(int((top-1.-y0)/.42)):
            L=.55 if j%2 else .36; y=y0+.42*j
            for u,v in ((0,L),(w-L,w)): p.fine.box(u,v,y+.02,y+.40,0,.05,lintel,'stone','lrud')
    cornice(p,-.02,w+.02,top+.35,{**st,'trim':trim},1.1 if hi>8 else .8,rg.random()<.75); pipes(p,w,low,top,st,rg)
def side(k,a,b,d,o,low,top,ground,lk,st,rg,seed,windows=True,over=None):
    """A wall that does not face the street: plain, with a few windows when it stands free."""
    w=float(np.hypot(*(b-a))); p=Pen(k,a,d,o); p.face(0,w,low,top+.1,0,st['wall'],st['kind'],(.75,1.)); g=ground(w/2) if over is None else max(over,ground(w/2))      # over: the roof of the house next door
    if windows and w>1.9 and top-g>3.6:
        n=max(1,int((top-g-1.2)/3.0)); q=max(1,int(w/2.7)); big=rg.random()<.4; wide_=rg.random(q)<.3
        for f in range(n):
            for i in range(q):
                if rg.random()<.88: window(p,w*(i+.5)/q,g+1.1+3.0*f+(.0 if n<2 else (top-g-1.2-3.0*n)*f/n),1.75 if wide_[i] else 1.0,1.5 if big or not wide_[i] else 1.2,st,rg.random(),full=False)
    if w>3.5 and top-g>4: pipes(p,w,low,top,st,rg,w>9); [p.run(0,w,[(0,y-.07),(.05,y-.05),(.05,y+.05),(0,y+.07)],tint(st['wall'],1.12),ends=False) for y in ([g+3.2] if rg.random()<.6 else [])]
    p.run(0,w,[(0,top),(.05,top+.02),(.05,top+.40),(-.2,top+.42),(-.2,top-.2)],st['trim'],ends=False)
