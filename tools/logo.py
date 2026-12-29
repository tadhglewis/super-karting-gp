"""tools/logo.py: draws the logo out of the letters of Barlow Condensed ExtraBold Italic, as outlines, so it looks the same everywhere.
Writes godot/art/logo.svg (white and yellow, for dark pictures), web/logo-ink.svg (black, for the yellow loading screen) and the same for the game. Needs fonttools."""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
H=os.path.dirname(os.path.abspath(__file__))+'/..'; F=TTFont(H+'/godot/fonts/BarlowCondensed-ExtraBoldItalic.ttf'); G=F.getGlyphSet(); C=F.getBestCmap(); U=F['head'].unitsPerEm; CAP=F['OS/2'].sCapHeight
KERN={}
def word(t,x,base,high,gap=0.0):
    """The outline of a word with capitals `high` units tall whose first letter starts at x. Gives the path and where it ends."""
    k=high/CAP; pen=SVGPathPen(G,ntos=lambda v:('%.1f'%v).rstrip('0').rstrip('.')); at=x; hi=x
    for i,c in enumerate(t):
        g=G[C[ord(c)]]; b=BoundsPen(G); g.draw(b)
        if i==0: at-=b.bounds[0]*k
        g.draw(TransformPen(pen,(k,0,0,-k,at,base))); hi=at+b.bounds[2]*k; at+=g.width*k+gap*k
    return pen.getCommands(),hi
LEAN=0.19       # The slope of the letters, so that everything leans the same way
def bar(x,y,w,h): return f'M{x+LEAN*h:.1f} {y:.1f}h{w:.1f}l{-LEAN*h:.1f} {h:.1f}h{-w:.1f}z'
def logo(word_colour,big_colour,badge,badge_ink,red,white,pad=6):
    big,end=word('KARTING',0,300,190,-6); sup,send=word('SUPER',41,96,86,14)
    left=42; o=[]
    gx=end+20; gh=190; gw=172; r=16      # The badge stands on the line of the big word
    o.append(f'<path fill="{word_colour}" d="{sup}"/><path fill="{big_colour}" d="{big}"/>')
    gp,ge=word('GP',0,0,118,-8); gp,ge=word('GP',gx+LEAN*36+(gw-ge+LEAN*118)/2-3,300-37,118,-8)
    sk=LEAN; o.append(f'<path fill="{badge}" stroke="{badge}" stroke-width="{r}" stroke-linejoin="round" d="M{gx+LEAN*gh+r/2:.1f} {110+r/2:.1f}h{gw-r:.1f}l{-LEAN*(gh-r):.1f} {gh-r}h{-(gw-r):.1f}z"/><path fill="{badge_ink}" d="{gp}"/>')
    # The kerb: from the end of SUPER to over the badge, red and white, getting shorter as if it went by
    x=send+22; y=96-36; to=gx+LEAN*(gh+14)+gw-LEAN*36; n=9; q=0.86; total=(1-q**n)/(1-q); w=(to-x)/total
    a=[[],[]]
    for i in range(n): a[i%2].append(bar(x,y,w+.4,36)); x+=w; w*=q
    o.append(f'<path fill="{red}" d="{"".join(a[0])}"/><path fill="{white}" d="{"".join(a[1])}"/>')
    W=to+LEAN*36+pad*2; T=0; return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{-pad} {T} {W:.0f} {306-T}" width="{W:.0f}" height="{306-T}">{"".join(o)}</svg>'
if __name__=='__main__':
    INK='#090a0b'; Y='#f5ba0d'; W='#f7f7f2'; R='#e5231b'
    open(H+'/godot/art/logo.svg','w').write(logo(Y,W,Y,INK,R,W)); open(H+'/godot/art/logo_ink.svg','w').write(logo(INK,INK,INK,Y,R,W))
