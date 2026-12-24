from eng import *
IC=S+'l20s/'; CX=G+'assets/codex/skills/'
SD=seq
def L(k): return seq(L20+'an_'+k)
GH=lambda:Image.open  # unused
def gobs(*p): return [dict(x=x,y=y,**k) for x,y,k in p]
def order(s,things):
    for _,d in sorted(things,key=lambda a:a[0]): d()
def meteor():
    H=hero('archmage_girl'); met=cells(FX+'meteor.png',192,192); bl=cells(FX+'meteor_blast.png',256,256); cr=one(FX+'meteor_crater.png'); fi=cells(FX+'meteor_fire.png',96,80)
    TX,TY,HX,HY,hit=430,205,140,215,1.8; go=gobs((TX-44,TY-18,dict(dies=hit+.03,fly=-46)),(TX+50,TY-6,dict(dies=hit+.03,fly=44)),(TX+4,TY+32,dict(dies=hit+.03,fly=10))); done=[0]
    def sc(s,t):
        q=t-hit; s.dark(.34*ease((t-.6)/.5)*(1-ease(q/.12)) if q<0 else .1)
        if q>=0: s.put(alpha(cr,1-ease((q-3)/.8)),TX,TY+80)
        circle(s,'star_circle',TX,TY,t,.6,hit)
        order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'raise',.4,hold=.6))]); s.hands(HX,HY,t,.5,1.3,(1,.62,.3))
        k=(t-1.2)/(hit-1.2)
        if 0<=k<1:
            k=k**1.35; x=TX-26-260*(1-k); y=TY-46-310*(1-k); s.light(TX,TY,60+170*k,(255,150,60),.9*k)
            for e in (2,1): s.mid(alpha(ani(met,t,16,True),.22*(3-e)),x-22*e,y-26*e)
            s.mid(ani(met,t,16,True),x,y)
        if q>=0:
            if not done[0]: done[0]=1; s.spray(t,TX,TY,60,230,[(255,176,70),(54,42,40),(255,230,150)],1.0,up=190,g=600)
            v=1-ease((q-3)/.7)
            if q>.25:
                for dx,dy,o in ((-52,8,0),(44,2,.3),(-4,34,.6),(8,-22,.15)): s.put(alpha(ani(fi,t+o,12,True),v*ease((q-.25)/.3)),TX+dx,TY+dy+14)
            im=ani(bl,q-.05,13)
            if im: s.put(im,TX,TY+98)
            s.light(TX,TY,300,(255,150,60),1.4*(1-ease(q/.6))+.5*v); s.flash((255,246,220),.75 if q<.07 else .25 if q<.13 else 0); s.shake(7*(1-q/.5) if q<.5 else 0)
        s.draw_parts(t)
    return Film(seconds=5.6),sc,('METEOR','Archmage  ·  Level 10',CX+'meteor.png'),(.9,1.6,1.9,2.2,3,4.5)
def skel(s,sk,x,y,t,at,tx,atk=99,gr=None):
    q=t-at
    if q<0: return
    up=q-.6
    if gr and q<1.7:
        gi=gr[int(q*13)] if q<8/13 else (gr[8+int(q*12)%8] if q<1.15 else (gr[max(0,7-int((q-1.15)*14))] if q<1.15+8/14 else None)); s.put(gi,x,y+44)
    if up>=0:
        if up<8/9: s.put(sk['rise'][int(up*9)],x,y+14)
        else:
            w=up-1.0; k=ease(w/1.0) if w>0 else 0; X=x+(tx-x)*k; s.shadow(X,y,44)
            im=ani(sk['walk'],w,12,True) if 0<w<1.0 else ani(sk['idle'],t,8,True)
            if w>=1.0: im=ani(sk['atk'],w-1.0,10) or im
            s.put(im,X,y+14)
def SK(): return {a:cells(G+'assets/enemies/skeleton_knight.png',160,152,r) for a,r in (('idle',2),('walk',5),('atk',8),('rise',9),('fall',10))}
def raising():
    H=hero('necromancer_boy'); sk=SK(); gr=cells(FX+'grave.png',160,160); HX,HY=130,205; sp=[(270,150,1.0,430),(262,250,1.25,424)]; go=gobs((496,150,dict(dies=4.15,flash=[4.05])),(490,250,dict(dies=4.4,flash=[4.3])))
    def sc(s,t):
        s.dark(.3*ease((t-.4)/.6)*(1-ease((t-3.6)/.8))+.04)
        for x,y,a,_ in sp: circle(s,'soul_circle',x,y,t,a-.45,a+1.3)
        order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'channel',.45,fps=6,hold=1.4))]+[(p[1]+1,lambda p=p:skel(s,sk,p[0],p[1],t,p[2],p[3],gr=gr)) for p in sp])
        book(s,HX,HY,t,.2,2.8)
        for x,y,a,_ in sp: s.light(x,y-20,150,(150,90,255),.75*ease((t-a)/.3)*(1-ease((t-a-1.3)/.5)))
    return Film(seconds=5.6),sc,('RAISE SKELETON','Necromancer  ·  Level 10',CX+'raise_skeleton.png'),(.9,1.5,2,3,4.1,5)
def chain():
    H=hero('archmage_boy'); zap=L('zap'); HX,HY=140,205; P=[(340,140),(430,235),(505,150),(585,225)]; at=[1.0,1.2,1.4,1.6]
    go=gobs(*[(x,y+34,dict(dies=2.35+i*.06,fly=20,flash=[at[i],at[i]+.2,at[i]+.4,2.2])) for i,(x,y) in enumerate(P)]); done=set()
    def sc(s,t):
        s.dark(.42*ease((t-.3)/.4)*(1-ease((t-2.6)/.7)))
        for i,(x,y) in enumerate(P):
            if at[i]<t<2.4: s.light(x,y,120,(90,160,255),.7+.5*math.sin(t*47+i))
        order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'throw',.5))]); hx,hy=HX+34,HY-52
        if .35<t<1.0:
            k=(t-.35)/.65; s.light(hx,hy,100*k,(110,180,255),1); f=int(t*FPS)
            for i in range(4): a=i*1.6+f*.5; s.bolt((hx,hy),(hx+math.cos(a)*26*k,hy+math.sin(a)*24*k),f//2*7+i,.45,2)
        pts=[(hx,hy)]+P
        for i in range(4):
            q=t-at[i]
            if 0<=q<(.95 if t<2.0 else 0) or 2.15<=t<2.35:
                w=1.15 if q<.1 or t>2.15 else .6+.25*math.sin(t*60+i); s.bolt(pts[i],P[i],int(t*FPS)//2*13+i,w,7)
            if q>=0:
                if i not in done: done.add(i); s.spray(t,*P[i],26,190,[(255,240,170),(120,200,255),(255,255,255)],.6)
                s.mid(ani(zap,q,15),*P[i])
            q=t-2.2
            if q>=0:
                if i+9 not in done: done.add(i+9); s.spray(t,*P[i],30,240,[(255,240,170),(120,200,255),(255,255,255)],.8,up=60,g=300)
                s.mid(ani(zap,q,13),*P[i])
        s.flash((200,226,255),.55 if 0<=t-1.0<.05 else .4 if 0<=t-2.2<.06 else 0); s.shake(4 if 1<t<1.12 else 5*(1-(t-2.2)/.35) if 2.2<t<2.55 else 0); s.draw_parts(t)
    return Film(seconds=4.4),sc,('CHAIN LIGHTNING','Archmage  ·  Level 15',IC+'ic_chain3.png'),(.8,1.05,1.3,1.7,2.23,2.5)
def frozen():
    H=hero('archmage_girl'); melt=L('spire_melt'); brk=L('spire_break'); fr=one(L20+'frost_3.png'); HX,HY=320,185; hit=1.1; bk=3.2
    P=[(185,150),(455,150),(170,235),(320,275),(470,238),(320,98)]; go=[dict(x=x,y=y,dies=bk+.05,froze=hit+.1,sx=x+(x-HX)*.45,sy=y+(y-HY)*.3) for x,y in P]; done=set()
    def sc(s,t):
        s.dark(.25*ease((t-.4)/.5)*(1-ease((t-3.3)/.6)))
        q=t-hit
        if q>=0:
            k=smooth(q/.3); im=scale(fr,.4+1.3*k,.4+1.1*k); s.mid(alpha(im,.9*(1-ease((t-3.9)/.6))),HX,HY); s.light(HX,HY,340,(120,200,255),1.0*(1-ease(q/.5))+.35*(1-ease((t-bk)/.6)))
            if q<.45: s.ring(HX,HY,40+q*620,(236,250,255,255),4); s.ring(HX,HY,24+q*560,(110,190,255,255),3)
        else: circle(s,'star_circle',HX,HY,t,.35,hit,.7)
        T=[]
        for i,g in enumerate(go):
            m=smooth(t/1.1); x,y=g['sx']+(g['x']-g['sx'])*m,g['sy']+(g['y']-g['sy'])*m; d=q-math.hypot(g['x']-HX,(g['y']-HY)*1.6)/900
            def dr(g=g,x=x,y=y,d=d,i=i):
                a=dict(g,x=x,y=y,walk=q<0); b=t-bk
                if d>=0 and b<0: s.put(melt[max(0,8-int(d*26))],x,y+10)
                s.gob(a,t if d<0 else min(t,99),((.5,.8,1.3),(20,50,90)) if d>=0 else None)
                if d>=0 and b<0: s.put(melt[max(5,8-int(d*20))],x,y+22)
                if b>=0:
                    if i not in done: done.add(i); s.spray(t,x,y-30,26,220,[(236,250,255),(130,200,240),(80,150,210)],.9,up=110,g=520,size=3)
                    im=ani(brk[2:],b,14); 
                    if im: s.put(im,x,y+10)
            T.append((g['y'],dr))
        order(s,T+[(HY,lambda:s.hero(H,HX,HY,t,'channel',.35,fps=6,hold=.2))])
        if .4<t<hit: s.light(HX,HY-40,120,(130,210,255),(t-.4)*1.5)
        s.flash((225,244,255),.6 if 0<=q<.06 else .3 if 0<=t-bk<.05 else 0); s.shake(6*(1-q/.4) if 0<q<.4 else 5*(1-(t-bk)/.35) if 0<t-bk<.35 else 0)
        for i in range(2):
            if hit<t<bk: s.parts.append([t,HX+s.r.uniform(-260,260),HY+s.r.uniform(-140,90),s.r.uniform(-14,-4),s.r.uniform(18,34),0,(230,246,255),1.3,2])
        s.draw_parts(t)
    return Film(seconds=5.0),sc,('FROZEN RING','Archmage  ·  Level 20',IC+'ic_frozen2.png'),(.9,1.15,1.4,2.5,3.25,3.5)
def orb(s,x,y,t,c,r=7):
    a=ImageDraw.Draw(s.f)
    for k,col in ((1.6,c[0]),(1.1,c[1]),(.6,c[2])): R=r*k+math.sin(t*30)*.8; a.ellipse((x-R,y-R,x+R,y+R),fill=col)
def star4(s,x,y,r,rot,cols):
    a=ImageDraw.Draw(s.f)
    for k,col in cols:
        p=[]
        for i in range(16): R=(r if i%4==0 else r*.55 if i%4==2 else r*.26)*k; an=rot+i*math.tau/16; p.append((x+math.cos(an)*R,y+math.sin(an)*R))
        a.polygon(p,fill=col)
STAR=((1.35,(34,60,190,255)),(1.1,(90,170,255,255)),(.85,(255,214,110,255)),(.6,(255,255,240,255)))
def volley(s,t,shots,HX,HY,go,mk,trail,burst,light):
    for a,g in shots:
        k=(t-a)/.42; x0,y0=HX+30,HY-50; x1,y1=g['x'],g['y']-34
        if 0<=k<1:
            x,y=x0+(x1-x0)*k,y0+(y1-y0)*k-math.sin(k*math.pi)*16; s.light(x,y,90,light,.9); s.spray(t,x,y,4,30,trail,.45); s.draw_parts(t); mk(x,y,t)
        elif 0<=k-1<1.4: burst(x1,y1,t-a-.42,a)
def surge():
    H=hero('archmage_boy'); au=L50+'an_aura'; A=seq(au); HX,HY=150,225; zap=L('zap'); go=gobs((410,150,dict(flash=[2.62,3.42],dies=3.45)),(500,215,dict(flash=[2.92,3.72],dies=3.75)),(420,262,dict(flash=[3.22,4.02],dies=4.05)))
    shots=[(2.2+i*.3,go[i%3]) for i in range(6)]; done=set()
    def bu(x,y,q,a):
        s=F
        if a not in done: done.add(a); s.spray(a+.42,x,y,22,200,[(255,214,110),(120,190,255),(255,255,255)],.6)
        im=ani(zap,q,16); s.mid(im and scale(im,.75),x,y); s.light(x,y,120,(120,180,255),1-ease(q/.3))
    def sc(s,t):
        on=ease((t-.8)/.4)*(1-ease((t-4.8)/.4)); s.dark(.3*on); circle(s,'star_circle',HX,HY,t,.4,4.8,.75); s.light(HX,HY-40,210,(110,170,255),.9*on+.15*math.sin(t*9)*on)
        lift=round(14*on+2*math.sin(t*3)*on); im=ani(A,t,10,True) if on>0 else None
        if im and on<1: im=im.crop((0,int(im.height*(1-on)),im.width,im.height))
        order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go])
        if im: s.put(im,HX,HY+16)
        n=max(0,int((t-2.1)/.3)); s.hero(H,HX,HY-lift,t,'raise',.45,fps=7) if t<2.1 else s.hero(H,HX,HY-lift,t,'throw',2.1+min(n,5)*.3,fps=22)
        if im: f=alpha(im,.45); s.put(f,HX,HY+16)
        if on>.5 and s.r.random()<.7: s.parts.append([t,HX+s.r.uniform(-50,50),HY,0,-s.r.uniform(60,120),0,s.r.choice([(255,220,120),(120,190,255)]),.9,2])
        volley(s,t,shots,HX,HY-lift,go,lambda x,y,t:star4(s,x,y,17,t*9,STAR),[(120,190,255),(255,220,130)],bu,(120,180,255)); s.draw_parts(t); s.flash((220,236,255),.35 if 0<=t-.95<.06 else 0)
    F=Film(seconds=5.4); return F,sc,('ARCANE SURGE','Archmage  ·  Level 25',IC+'ic_surge.png'),(.7,1.0,1.8,2.5,3.1,3.9)
def basic(who,icon,title,sub,kind):
    H=hero(who); HX,HY=150,215; zap=L('zap'); sh=L('shards'); go=gobs((420,160,dict(flash=[1.02],dies=1.05)),(500,215,dict(flash=[1.82],dies=1.85)),(420,262,dict(flash=[2.62],dies=2.65))); shots=[(.6+i*.8,go[i]) for i in range(3)]; done=set()
    skull=scale(seq(L50+'an_burst')[8],.28)
    def bu(x,y,q,a):
        s=F
        if a not in done: done.add(a); s.spray(a+.42,x,y,34,220,[(255,214,110),(120,190,255),(255,255,255)] if kind=='star' else [(180,90,255),(170,255,170),(236,226,255)],.8)
        if kind=='star': s.mid(ani(zap,q,15),x,y); s.light(x,y,170,(150,190,255),1-ease(q/.4))
        else:
            im=ani(sh,q,14); s.mid(im and scale(im,.8),x,y); s.light(x,y,170,(170,110,255),1-ease(q/.4)); s.mid(alpha(skull,1-ease((q-.2)/.5)),x,y-30-q*50) if q<.7 else None
            for i in range(2):
                if q<.8: k=ease(q/.8); 
    def sc(s,t):
        s.dark(.2); order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'throw',max(.25,.25+.8*min(2,int((t-.25)/.8))),fps=12))]); 
        if kind!='star': book(s,HX-6,HY,t,.1,3.0)
        mk=(lambda x,y,t:star4(s,x,y,24,t*7,STAR)) if kind=='star' else (lambda x,y,t:s.mid(skull,x,y))
        volley(s,t,shots,HX,HY,go,mk,[(120,190,255),(255,220,130),(255,255,255)] if kind=='star' else [(180,90,255),(170,255,170)],bu,(130,180,255) if kind=='star' else (170,110,255)); s.draw_parts(t)
    F=Film(seconds=3.8); return F,sc,(title,sub,icon),(.5,.85,1.08,1.7,1.9,2.7)
def sage(): return basic('archmage_girl',IC+'ic_sage.png','ASTRAL SAGE','Archmage  ·  Level 30 passive: your basic attack becomes a star','star')
def sovereign(): return basic('necromancer_boy',IC+'ic_sovereign.png','SOUL SOVEREIGN','Necromancer  ·  Level 30 passive: your basic attack becomes a soul','skull')
def drain():
    H=hero('necromancer_girl'); D=L('drain'); V=L('vortex'); HX,HY=170,215; ex,ey=430,215; go=[dict(x=ex,y=ey,dies=3.6,flash=[1.0+.35*i for i in range(8)])]+gobs((540,150,{}))
    def sc(s,t):
        on=ease((t-.7)/.35)*(1-ease((t-3.5)/.25)); s.dark(.35*on+.03); 
        if on>0: im=ani(V,t,12,True); s.mid(alpha(im,on),ex,ey-34); s.light(ex,ey-34,150,(255,50,70),.8*on); s.light(HX,HY-40,130,(150,255,150),.6*on)
        w=ease((t-1)/2.6); go[0]['shake']=round(math.sin(t*50)*2*on)
        order(s,[(g['y'],lambda g=g:s.gob(g,t,((1-.35*w,1-.25*w,1-.2*w),(0,14*w,0)) if g is go[0] else None)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'channel',.3,fps=7,hold=2.7))])
        if on>0:
            x0,x1=HX+32,ex-20; w_=x1-x0; im=ani(D,t,14,True); o=Image.new('RGBA',(int(w_),64)); sh=int(-t*170)%192
            for k in range(-1,3): o.alpha_composite(im,(k*192-0+0,0)) if 0<=k*192<w_ else None
            wide=Image.new('RGBA',(192*4,64)); [wide.paste(im,(k*192,0)) for k in range(4)]; o=wide.crop((192-sh,0,192-sh+int(w_),64)); vis=int(w_*ease((t-.7)/.35)); o=o.crop((int(w_)-vis,0,int(w_),64)) if vis>0 else None
            if o: s.f.alpha_composite(alpha(o,on),(int(x1-vis),HY-50-32))
            if s.r.random()<.9: s.parts.append([t,HX+s.r.uniform(-24,24),HY+s.r.uniform(-60,0),0,-s.r.uniform(30,70),0,s.r.choice([(150,255,150),(210,255,190),(255,90,100)]),.8,2])
        book(s,HX-10,HY,t,.1,3.8); s.draw_parts(t)
    return Film(seconds=4.6),sc,('LIFE DRAIN','Necromancer  ·  Level 15',IC+'ic_drain.png'),(.6,.95,1.5,2.5,3.4,3.8)
def spear():
    H=hero('necromancer_boy'); SP=L('spear'); SHD=L('shards'); HX,HY=130,205; y=HY-46; v=720; t0=1.35; X=[330,430,530]; at=[t0+(x-HX-150)/v for x in X]
    go=gobs(*[(x,y+40,dict(dies=at[i]+.02,fly=70,flash=[at[i]])) for i,x in enumerate(X)]); done=set()
    def sc(s,t):
        s.dark(.3*ease((t-.3)/.5)*(1-ease((t-2.4)/.5))); order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'raise',.25,fps=7) if t<1.1 else s.hero(H,HX,HY,t,'throw',1.1,fps=11))])
        book(s,HX-92,HY+8,t,.1,2.6); im=ani(SP,t,14,True)
        if .45<t<t0:
            k=(t-.45)/.55; w=int(192*ease(k)); cx=HX+56-(26*ease((t-1.1)/.25)); s.light(cx,y-26,150,(170,110,255),.9*ease(k)); 
            if w>4: s.mid(im.crop((96-w//2,0,96+w//2,64)),cx,y-24+24*ease((t-1.1)/.25)); s.spray(t,cx+s.r.uniform(-w/2,w/2),y-24,3,26,[(180,90,255),(170,255,170),(230,220,200)],.5)
        if t>=t0:
            x=HX+56+(t-t0)*v
            for e in (3,2,1): s.mid(alpha(im,.18*(4-e)),x-24*e,y)
            s.mid(im,x,y); s.light(x+50,y,170,(170,110,255),1.0); 
            if x<800: s.spray(t,x-40,y,8,50,[(180,90,255),(170,255,170)],.7)
        for i,xx in enumerate(X):
            q=t-at[i]
            if q>=0:
                if i not in done: done.add(i); s.spray(t,xx,y,34,260,[(236,226,200),(180,90,255),(200,190,170)],.9,up=60,g=420,size=3)
                s.mid(ani(SHD,q,14),xx,y); s.light(xx,y,150,(180,120,255),1-ease(q/.35)); s.shake(5*(1-q/.25) if q<.25 else 0)
        s.draw_parts(t)
    return Film(seconds=3.8),sc,('BONE SPEAR','Necromancer  ·  Level 20',IC+'ic_spear3.png'),(.7,1.1,1.45,1.6,1.8,2.1)
def curse():
    H=hero('necromancer_girl'); SI=L('reap_sink'); ST=L('reap_strike'); ro=dress(one(L20+'rot2.png'),.6); HX,HY=130,215; TX,TY=430,205; a=1.0; hit=2.55
    go=gobs((340,185,{}),(418,266,dict(dies=4.3,flash=[4.25])),(525,188,{}),(508,258,dict(dies=4.5,flash=[4.45])),(334,250,{})); done=[0]
    for g in go: g['flash']=g.get('flash',[])+[hit+.05,hit+.5,hit+1.0,hit+1.5]
    def sc(s,t):
        on=ease((t-.7)/.5)*(1-ease((t-5.2)/.4)); s.dark(.42*on); q=t-a
        if on>0: k=smooth((t-.7)/.6); s.mid(alpha(scale(ro,.3+.95*k),.62*on),TX,TY+20)
        circle(s,'soul_circle',TX,TY+18,t,.6,hit+.2,1.3); s.light(TX,TY,260,(120,255,130),.55*on*(.85+.15*math.sin(t*11)))
        T=[]
        if q>=0:
            im=SI[8-int(q*11)] if q*11<8 else (SI[0] if t<hit-.45 else None)
            if im is None: k=t-(hit-.45); im=ST[min(8,int(k*9))] if t<hit+1.0 else (SI[min(8,int((t-hit-1.0)*11))] if t-hit-1.0<.8 else None)
            if im: T.append((TY-14,lambda:s.put(im,TX,TY+6)))
        sick=((.62,.95,.6),(10,34,6)) if t>hit else None
        for g in go: g['shake']=round(math.sin(t*40+g['x'])*2) if hit<t<hit+.5 else 0
        order(s,T+[(g['y'],lambda g=g:s.gob(g,t,sick)) for g in go]+[(HY,lambda:s.hero(H,HX,HY,t,'channel',.3,fps=6,hold=1.6))])
        if t>=hit:
            if not done[0]: done[0]=1; s.spray(t,TX,TY+20,70,260,[(150,255,130),(90,180,80),(190,110,255)],1.0,up=40)
            if t-hit<.4: s.ring(TX,TY+20,30+(t-hit)*560,(170,255,150,255),3)
            for g in go:
                if t<g.get('dies',99) and t<5.2 and s.r.random()<.35: s.parts.append([t,g['x']+s.r.uniform(-18,18),g['y']-s.r.uniform(10,60),s.r.uniform(-6,6),-s.r.uniform(20,50),0,s.r.choice([(150,255,130),(120,60,170),(80,150,70)]),.9,3])
        s.shake(6*(1-(t-hit)/.4) if 0<t-hit<.4 else 0); book(s,HX-4,HY,t,.1,3.4); s.draw_parts(t)
    return Film(seconds=5.8),sc,('CURSE OF DECAY','Necromancer  ·  Level 25',IC+'ic_curse.png'),(.9,1.4,2.0,2.62,3.2,4.35)
if __name__=='__main__':
    for n in sys.argv[1:]:
        f,sc,l,p=globals()[n](); f.render(n,sc,l,p)
