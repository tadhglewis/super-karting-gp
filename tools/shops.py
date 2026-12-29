"""The signs over the shops: sixteen made-up names on one picture, art/shops.png.
Run: python3 tools/shops.py godot"""
import sys
from PIL import Image,ImageDraw,ImageFont
D=sys.argv[1]; W,H=512,128; F=D+'/fonts/'; import glob; fonts=sorted(glob.glob(F+'*.ttf'))
S=[('CAFÉ CORSA','#1d3b2c','#f0e2bd'),('FOGLINE BOOKS','#23314d','#f2efe6'),('HALF MOON BAKERY','#f1e6cf','#7a3420'),('LUNA TRATTORIA','#7d1f1c','#f6e7c4'),('CABLE & CREAM','#f3efe6','#25506b'),("PIPPO'S DELI",'#20603c','#ffffff'),('ANCHOR HARDWARE','#b5381f','#fff4dc'),('SEVEN HILLS BARBER','#16181c','#e9c46a'),
 ('PRETZEL & PINT','#4a2c17','#f2c879'),('THE BLUE GULL','#2b6f94','#fdf6e3'),('LANTERN DIM SUM','#a51d22','#f7d774'),('BAYSIDE CLEANERS','#e9eef0','#1b5a80'),('TIN WHISTLE BAR','#12291f','#d9b45b'),('LITTLE OWL RECORDS','#e2a52b','#20160f'),('CORNER GROCERY','#2f6b3a','#fff7d6'),('WHARF NOODLES','#f4ead6','#a3261f')]
im=Image.new('RGB',(W*2,H*8))
for i,(t,b,f) in enumerate(S):
    x,y=i%2*W,i//2*H; d=ImageDraw.Draw(im); d.rectangle((x,y,x+W,y+H),fill=b); d.rectangle((x+9,y+9,x+W-10,y+H-10),outline=f,width=3); s=92
    while True:
        q=ImageFont.truetype(fonts[i%len(fonts)],s); l,u,r,o=d.textbbox((0,0),t,font=q)
        if r-l<W-64 and o-u<H-44: break
        s-=2
    d.text((x+W/2-(l+r)/2,y+H/2-(u+o)/2),t,font=q,fill=f)
im.save(D+'/art/shops.png',optimize=True)
