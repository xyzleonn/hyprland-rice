#!/usr/bin/env python3
"""Draws blumenwiese.png and blumenwiese-tall.png (for an upright monitor): a meadow in big pixels.
Needs Pillow and NumPy. Everything here is drawn from scratch.

Both show the same scene. The picture is a window into it: OX and OY say where its top left corner lies."""
import math, random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

DOT = 5
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16

def frame(w, h, ox, oy):
    global W, H, OX, OY, X, Y, BY, END
    W, H, OX, OY = w, h, ox, oy
    Y, X = np.mgrid[oy:oy + h, ox:ox + w]
    BY = BAYER[Y % 4, X % 4]
    END = oy + h  # below the last row
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)
def ramp(v, cols):  # colors with dithering in between
    c = np.array([hx(s) for s in cols]); k = len(c) - 1
    v = np.clip(v, 0, 1) * k; i = np.minimum((v + BY - .02).astype(int), k); return c[i]
def lay(img, mask, cols, v): img[mask] = ramp(v, cols)[mask]
def poly(p):
    m = Image.new('1', (W, H)); ImageDraw.Draw(m).polygon([(x - OX, y - OY) for x, y in p], fill=1); return np.array(m)
def ell(x, y, a, b): return ((X - x) / a) ** 2 + ((Y - y) / b) ** 2 < 1
def put(img, x, y, w, h, color):  # a box, in places of the scene
    x0, y0, x1, y1 = (max(0, v) for v in (x - OX, y - OY, x - OX + w, y - OY + h)); img[y0:y1, x0:x1] = color

def meadow(name, clouds, blooms):
    R=random.Random(4);img=ramp((Y-OY)/(170-OY),['5fa8dc','7fc0e6','a5d8ee','cdeaf0','f3f4dc'])
    for cx,cy,s in clouds:
        m=np.zeros((H,W),bool)
        for a,b,c in((0,0,14),(-17,4,10),(18,3,11),(-31,8,6),(33,8,6),(6,-8,9)): m|=(X-cx-a*s)**2+(Y-cy-b*s)**2<(c*s)**2
        m&=Y<cy+10*s; lay(img,m,['c3d4ea','e3ecf4','ffffff'],1-(Y-cy+16*s)/(26*s))
    def ridge(b,ws,cols,d):
        t=np.array([b-sum(a*math.sin(x/w+p) for a,w,p in ws) for x in range(OX,OX+W)]);sl=np.gradient(t)
        lay(img,Y>=t[None,:],cols,1-((Y-t)/d)+sl[None,:]*-.5);return t
    ridge(140,[(18,36,1),(7,13,2),(3,5,0)],['8fb4d6','a6c6e0','c3dcea'],60)
    ridge(156,[(12,50,3),(5,17,2)],['6fa8b0','86bdb6','a8d3bd'],50)
    ridge(172,[(8,60,.5),(4,19,1)],['4f9a78','69b27c','93cc84'],44)
    # ruined arch + statue
    st=['4c5a68','6d7d86','93a29f','c3cbb8','e6e6cc']
    def block(x,y,w,h): lay(img,(X>=x)&(X<x+w)&(Y>=y)&(Y<y+h),st,1-(X-x)/w*.8-(((X*7+Y*13)%23)<2)*.2)
    for x in(300,372): block(x,104,17,92);block(x-4,98,25,7);block(x-4,190,25,8)
    arc=((X-344.5)/45)**2+((Y-100)/42)**2; ar=(arc<1)&(arc>.52)&(Y<100)&~((X>352)&(X<366)); lay(img,ar,st,1-(X-300)/95)
    # statue hero with sword inside meadow
    sx=344
    lay(img,(abs(X-sx)<20)&(Y>=182)&(Y<200),st,1-(X-sx+20)/44)
    lay(img,(abs(X-sx)<15)&(Y>=176)&(Y<182),st,1-(X-sx+15)/30)
    lay(img,poly([(sx-14,177),(sx-10,136),(sx-5,124),(sx+5,124),(sx+10,136),(sx+14,177)]),st,1-(X-sx+12)/26)
    lay(img,ell(sx,117,6,7.5),st,1-(X-sx+6)/13);lay(img,poly([(sx-9,114),(sx,102),(sx+9,114)]),st,1-(X-sx+9)/18)
    lay(img,(abs(X-sx)<2)&(Y>140)&(Y<176),['e6e6cc'],X*0.);lay(img,(abs(X-sx)<7)&(Y>=144)&(Y<147),['e6e6cc'],X*0.)
    for _ in range(170):
        x=R.choice((300,372,340,330,352,388))+R.randrange(-4,16);y=R.choice((98,190,182,104,60))+int(abs(R.gauss(0,5)));
        put(img,x,y,2,2,hx(R.choice(['4f8f4a','6fb052','3c7748'])))
    t=ridge(200,[(7,70,2),(3,23,0)],['2f7d5c','4a9c5c','78bd5c','b4dc74'],74)
    # tree left
    tr=['2c2a33','4a3d3c','6e5746','96795a']
    lay(img,poly([(30,300),(48,214),(50,150),(38,96),(56,92),(66,140),(74,92),(88,86),(78,150),(80,214),(104,300)]),tr,(X-40)/50+((X*3+Y)%11<2)*-.25)
    for i in range(60):
        a=R.uniform(-30,150);b=R.uniform(-10,96);c=R.uniform(12,27)
        if a>105 and b>62:continue
        lay(img,ell(a,b,c,c*.72)&(((X*5+Y*3+i)%7)<6),['1f5a4c','2f7d55','4fa355','86c95a','c9e87a'],.55-((X-a)*-.35+(Y-b))/c*.42)
    # light rays
    for o,w,s in ((150,20,.17),(196,11,.12),(228,28,.16),(286,9,.1)):
        u=X+Y*.62-o; m=(u>0)&(u<w)&(BY<.62)&(Y<230); img[m]=img[m]*(1-s*1.6)+hx('fff6c4')*s*1.6
    # grass + flowers
    for _ in range(W*3):
        x=OX+R.randrange(W);y=R.randrange(int(t[x-OX])+2,END);h=R.randrange(2,5)
        put(img,x,y-h,1,h,hx(R.choice(['2f7d5c','8fce66','c4e584','3d8d58'])))
    for _ in range(blooms):
        x=int(R.gauss(290,120));x=x if OX+2<=x<=OX+W-4 else OX+R.randrange(2,W-3);y0=int(t[x-OX])+6;y=min(END-4,int(y0+abs(R.gauss(0,30))));s=y>232
        c,l=R.choice([('5f8bff','cfe4ff'),('5f8bff','cfe4ff'),('7fb0ff','ffffff'),('9a86f0','e6dcff')])
        put(img,x,y-1,1,3,hx(c));put(img,x-1,y,3,1,hx(c));put(img,x,y,1,1,hx(l))
        if s: put(img,x,y-2,1,5,hx(c));put(img,x-2,y,5,1,hx(c));put(img,x-1,y-1,3,3,hx(l));put(img,x,y,1,1,hx('ffe58a'))
    # traveller from behind + cat
    def spr(rows,pal,x,y):
        for j,r in enumerate(rows):
            for i,c in enumerate(r):
                if c in pal: put(img,x+i,y+j,1,1,hx(pal[c]))
    tv=["......hhhh..........","....hhhhhhhh........","...hHhhhhhhhh....yy.","...hHhhhhhhhh...yRRy","..hhHhhhhhhhhh..yRRy","..hhhhhhhhhhhh...yy.","..hhhHhhhhHhhh...b..","...hhHhhhhHhh....b..","..rrhhhhhhhhrr...b..",".rrrrhHhhHhrrrr..b..",".cccrhhhhhhrccc..b..","cccccchhhhcccccc.b..","ccCccchHhhccccCc.b..","ccCcccchhcccccCcsb..","ccCcccchhcccccCcsb..","ccCccccccccccccc.b..","ccCcccccccccccCc.b..","ccCCccccccccccCc.b..",".cCCcccccccccCc..b..",".gggggggggggggg..b..","..cCccccccccCc...b..","..cCccccccccCc...b..","...dd......dd....b..","...dd......dd....b..","...bb......bb....b.."]
    spr(tv,dict(h='f2f0f4',H='c9c3dc',c='f7f3ea',C='cdc6d6',r='d8483c',g='e3b04b',b='6b4a35',y='e3b04b',R='e8443c',s='f3cfb4',d='4a4358'),214,186)
    ct=["k....k......","kk..kk......","kkkkkk....k.","kyKkyk.....k","kkkkkk.....k",".kkkkkkkkkk.",".kkkkkkkkkk.",".kkkkkkkkkk.",".kk.kk.kk.kk",".k..k...k..k"]
    spr(ct,dict(k='2b2735',K='2b2735',y='ffd75e'),244,205)
    for _ in range(46): put(img,R.randrange(max(110,OX),OX+W-3),R.randrange(90,240),1,1,hx(R.choice(['fffbd0','ffffff','cfe4ff'])))
    Image.fromarray(img.astype('uint8')).resize((W*DOT,H*DOT),0).convert('P',palette=Image.ADAPTIVE,colors=256).save(Path(__file__).parent/name,optimize=True)

frame(512, 288, 0, 0)
meadow('blumenwiese.png', ((90, 50, 1.3), (300, 34, 1), (390, 70, 1.5), (200, 84, .8), (20, 96, 1), (478, 40, .8)), 640)
frame(216, 384, 188, -96)
meadow('blumenwiese-tall.png', ((262, -34, 1.5), (372, -62, .9), (300, 34, 1), (390, 70, 1.5), (212, 78, 1)), 420)
