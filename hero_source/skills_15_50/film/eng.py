"""Film kit: real map, real figures. One dot of art is one dot of the game at normal size."""
import json,math,os,random,subprocess,sys,glob
import numpy as np
from PIL import Image,ImageDraw,ImageFont
G='/home/user/unwritten-crown/'; S='/tmp/claude-0/s/629872815207/scratchpad/'; L20=S+'l20s/'; L50=S+'l50s/'; FX=G+'assets/fx/'
FPS=30
def cells(p,w,h,row=0,k=1.0):
    s=Image.open(p).convert('RGBA'); o=[]
    for i in range(s.width//w):
        c=s.crop((i*w,row*h,i*w+w,row*h+h))
        if k!=1: c=c.resize((round(w*k),round(h*k)),Image.LANCZOS)
        o.append(c)
    return o
def seq(d): return [Image.open(f).convert('RGBA') for f in sorted(glob.glob(d+'/*.png'))]
def one(p): return Image.open(p).convert('RGBA')
def flip(l): return [i.transpose(Image.FLIP_LEFT_RIGHT) for i in l]
def scale(im,k,ky=None): return im.resize((max(1,round(im.width*k)),max(1,round(im.height*(ky or k)))),0)
def hero(who,row=2):
    d=G+'assets/hero/%s/'%who; b=cells(d+'base.png',144,136,row)
    return {'idle':b[:8],'walk':b[8:16],'raise':cells(d+'skill_raise.png',144,136,row),'channel':cells(d+'skill_channel.png',144,136,row),'throw':cells(d+'skill_throw.png',144,136,row)}
_g=None
def GOB():
    global _g
    if _g is None: _g={a:flip(cells(G+'assets/enemies/goblin_warrior.png',168,166,r,.86)) for a,r in (('idle',0),('move',1),('attack',2),('death',3))}
    return _g
_sh=one(FX+'shadow.png'); _gw=Image.open(FX+'cast_glow.png'); GLOW=[scale(g,.5) for g in cells(FX+'cast_glow.png',_gw.width//6,_gw.height)]
FONT={}
def font(n,s):
    if (n,s) not in FONT: FONT[(n,s)]=ImageFont.truetype(S+'skf/%s.ttf'%n,s)
    return FONT[(n,s)]
def tint(im,c,add=(0,0,0)):
    a=np.array(im).astype(float); a[...,:3]=a[...,:3]*np.array(c)+np.array(add); return Image.fromarray(a.clip(0,255).astype('uint8'))
def alpha(im,k):
    if k>=1: return im
    a=np.array(im); a[...,3]=(a[...,3]*max(0,k)).astype('uint8'); return Image.fromarray(a)
def ease(t): return max(0.,min(1.,t))
def smooth(t): t=ease(t); return t*t*(3-2*t)
def ani(L,t,fps,loop=False):
    i=int(t*fps); 
    if t<0: return None
    return L[i%len(L)] if loop else (L[i] if i<len(L) else None)
def dress(im,desat): # calmer colours
    a=np.array(im).astype(float); g=a[...,:3].mean(-1,keepdims=True); a[...,:3]=a[...,:3]*(1-desat)+g*desat; return Image.fromarray(a.clip(0,255).astype('uint8'))
class Film:
    def __init__(s,W=640,H=360,ox=170,oy=160,seconds=6.0,seed=3):
        s.W,s.H,s.T=W,H,seconds; bg=one(S+'shot_blank.png'); s.bg=bg.crop((ox,oy,ox+W,oy+H)); s.r=random.Random(seed); s.f=None; s.sh=0; s.yy,s.xx=np.mgrid[0:H,0:W]
        s.parts=[]; s.last=0
    def put(s,im,x,y):
        if im is None: return
        x0,y0=int(x)-im.width//2,int(y)-im.height; l,t=max(0,-x0),max(0,-y0)
        if x0>=s.W or y0>=s.H or l>=im.width or t>=im.height: return
        s.f.alpha_composite(im.crop((l,t,im.width,im.height)),(x0+l,y0+t))
    def mid(s,im,x,y):
        if im is not None: s.put(im,x,y+im.height//2)
    def shadow(s,x,y,w): s.mid(_sh.resize((int(w),int(w*.42))),x,y)
    def light(s,x,y,r,c,k):
        if k<=0.01: return
        x0,x1,y0,y1=max(0,int(x-r)),min(s.W,int(x+r)),max(0,int(y-r*.7)),min(s.H,int(y+r*.7))
        if x1<=x0 or y1<=y0: return
        d=np.clip(1-np.hypot(s.xx[y0:y1,x0:x1]-x,(s.yy[y0:y1,x0:x1]-y)/.7)/r,0,1)**1.5*k
        a=np.array(s.f); b=a[y0:y1,x0:x1,:3].astype(float); b=b*(1+d[...,None]*np.array(c)/255)+d[...,None]*np.array(c)*.07; a[y0:y1,x0:x1,:3]=b.clip(0,255); s.f=Image.fromarray(a)
    def dark(s,k,tone=(1,.95,.75)):
        if k<=0: return
        a=np.array(s.f).astype(float); a[...,:3]*=1-k*np.array(tone); s.f=Image.fromarray(a.astype('uint8'))
    def flash(s,c,k):
        if k>0: s.f=Image.blend(s.f,Image.new('RGBA',s.f.size,c+(255,)),min(.6,k*.7))
    def hero(s,H,x,y,t,move=None,at=0,fps=7.,hold=None):
        q=t-at; s.shadow(x,y,40); im=None
        if move and q>=0:
            L=H[move]
            if hold and q*fps>=4:
                h=q-4/fps
                im=L[3+int(h*5)%2] if h<hold else (L[5+int((h-hold)*fps)] if 5+int((h-hold)*fps)<8 else None)
            else: im=ani(L,q,fps)
        s.put(im or ani(H['idle'],t,6,True),x,y+24)
    def hands(s,x,y,t,a,b,c,spots=((18,-86),(28,-86))):
        if a<t<b:
            for hx,hy in spots: s.mid(tint(ani(GLOW,t,14,True),c),x+hx,y+hy)
    def gob(s,g,t,col=None):
        x,y=g['x'],g['y']; d=g.get('dies',99); A=GOB()
        if t<d:
            im=ani(A['move'],t+g['x']*.01,10,True) if g.get('walk') else ani(A['idle'],(g['froze'] if g.get('froze') and t>g['froze'] else t)+g['x']*.013,7,True)
            if g.get('flash') and any(0<=t-h<.09 for h in g['flash']): im=tint(im,(3,3,3))
            elif col: im=tint(im,*col)
            s.shadow(x,y,46); s.put(im,x+g.get('shake',0),y+6)
        else:
            q=t-d; fly=smooth(q/.4)*g.get('fly',0); im=ani(A['death'],q,10) or A['death'][-1]
            if q<.08: im=tint(im,(3,3,3))
            elif col and q<.6: im=tint(im,*col)
            s.put(alpha(im,1-ease((q-g.get('lie',2.2))/.5)),x+fly,y+6)
    def dots(s,pts,c,size=2):
        a=ImageDraw.Draw(s.f)
        for x,y in pts: a.rectangle((int(x),int(y),int(x)+size-1,int(y)+size-1),fill=c)
    def spray(s,t,x,y,n,v,c,life=.8,up=0,g=0,size=2,flat=.6):
        for _ in range(n):
            a=s.r.uniform(0,math.tau); q=s.r.uniform(.4,1)*v; s.parts.append([t,x,y,math.cos(a)*q,math.sin(a)*q*flat-up*s.r.uniform(.4,1),g,s.r.choice(c),life*s.r.uniform(.5,1),s.r.choice([size,size,size+1])])
    def draw_parts(s,t):
        a=ImageDraw.Draw(s.f); keep=[]
        for p in s.parts:
            q=t-p[0]
            if q<p[7]:
                keep.append(p); 
                if q>=0:
                    x=p[1]+p[3]*q; y=p[2]+p[4]*q+p[5]*q*q/2; z=p[8] if q<p[7]*.7 else max(1,p[8]-1); a.rectangle((int(x),int(y),int(x)+z-1,int(y)+z-1),fill=p[6]+(255,))
        s.parts=keep
    def bolt(s,a,b,seed,w=1.0,branches=6,c=((24,34,120),(70,150,255),(236,248,255))):
        r=random.Random(seed); (x0,y0),(x1,y1)=a,b; L=math.hypot(x1-x0,y1-y0); n=max(4,int(L/13)); nx,ny=-(y1-y0)/max(1,L),(x1-x0)/max(1,L); P=[]
        for i in range(n+1):
            k=i/n; o=0 if i in(0,n) else r.uniform(-1,1)*11*w; P.append((x0+(x1-x0)*k+nx*o,y0+(y1-y0)*k+ny*o))
        B=[]
        for _ in range(branches):
            i=r.randrange(1,n); x,y=P[i]; q=[(x,y)]; an=math.atan2(y1-y0,x1-x0)+r.choice([-1,1])*r.uniform(.5,1.1)
            for _ in range(r.randrange(2,5)): x+=math.cos(an)*r.uniform(6,13)*w; y+=math.sin(an)*r.uniform(6,13)*w; an+=r.uniform(-.7,.7); q.append((x,y))
            B.append(q)
        d=ImageDraw.Draw(s.f)
        for col,wm,wb in ((c[0],9,5),(c[1],5,3),(c[2],2,1)):
            for q in B: d.line(q,fill=col+(255,),width=max(1,int(wb*w)))
            d.line(P,fill=col+(255,),width=max(1,int(wm*w)))
        return P
    def ring(s,x,y,r,c,w=2,flat=.62):
        ImageDraw.Draw(s.f).ellipse((x-r,y-r*flat,x+r,y+r*flat),outline=c,width=w)
    def shake(s,k): s.sh=max(s.sh,k)
    def render(s,name,scene,label,picks):
        Z=1920//s.W; out=S+'skf/out/%s.mp4'%name
        p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r',str(FPS),'-i','-','-c:v','libx264','-preset','veryfast','-crf','18','-pix_fmt','yuv420p',out],stdin=subprocess.PIPE)
        title,sub,icon=label; ic=one(icon).resize((144,144),0); n=int(s.T*FPS); pk=[min(n-1,int(x*FPS)) for x in picks]; got=[]
        plate=Image.new('RGBA',(1920,190),(0,0,0,0)); d=ImageDraw.Draw(plate); d.rectangle((40,14,40+160,14+160),fill=(12,12,16,235),outline=(197,163,106,255),width=4); plate.alpha_composite(ic,(48,22))
        for ox,oy in ((3,3),(0,0)):
            col=(0,0,0,220) if ox else (242,222,170,255); d.text((226+ox,34+oy),title,font=font('Cinzel-Bold',58),fill=col); d.text((228+ox,112+oy),sub,font=font('Inter-SemiBold',32),fill=(0,0,0,220) if ox else (232,228,218,255))
        for i in range(n):
            t=i/FPS; s.f=s.bg.copy(); s.sh=0; scene(s,t)
            if s.sh>0:
                m=s.sh; dx,dy=s.r.uniform(-m,m),s.r.uniform(-m,m); u=s.f.copy(); u.alpha_composite(s.f.transform(s.f.size,Image.AFFINE,(1,0,round(dx),0,1,round(dy)))); s.f=u
            k=min(ease(t/.25),ease((s.T-t)/.25)); im=s.f.convert('RGB')
            if k<1: im=Image.blend(Image.new('RGB',im.size),im,k)
            big=im.resize((s.W*Z,s.H*Z),0).convert('RGBA'); big.alpha_composite(plate,(0,870)); big=big.convert('RGB'); p.stdin.write(big.tobytes())
            if i in pk: got.append(big.resize((960,540),Image.BILINEAR))
        p.stdin.close(); p.wait(); o=Image.new('RGB',(960*3,540*((len(got)+2)//3)))
        for i,g in enumerate(got): o.paste(g,(i%3*960,i//3*540))
        o.resize((1920,o.height*2//3),Image.LANCZOS).save(S+'skf/out/%s.png'%name); print(name,n)
BOOK=cells(FX+'spellbook.png',80,80)
def book(s,x,y,t,a,b):
    q=t-a
    if q<0 or t>b+.5: return
    s.mid(BOOK[int(q*16)] if q<.5 else BOOK[8+int(q*11)%8] if t<b else BOOK[max(0,7-int((t-b)*16))],x+46,y-62+round(3*math.sin(t*3)))
    s.light(x+46,y-62,90,(150,100,255),.45)
def circle(s,kind,x,y,t,a,b,k=1.0):
    q=t-a
    if q<0 or t>b+.3: return
    n=kind; w,h={'star_circle':(292,185),'soul_circle':(180,116)}[kind]
    C=_c.setdefault(n,cells(FX+n+'.png',w,h)); im=C[min(5,int(q*16))] if q<.375 else C[6+int(q*13)%16]
    if k!=1: im=scale(im,k)
    s.mid(alpha(im,1-ease((t-b)/.3)),x,y)
_c={}
