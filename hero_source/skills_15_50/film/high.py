from low import *
def M(k): return seq(L50+'an_'+k)
def IH(k): return L50+k+'.png'
def halves(im):
    h=im.crop((0,0,im.width//2,im.height)); o=Image.new('RGBA',im.size); o.paste(h,(0,0)); o.paste(h.transpose(Image.FLIP_LEFT_RIGHT),(im.width//2,0)); return o
def wall():
    H=hero('archmage_boy'); lo=[halves(i) for i in M('wall_loop')]; si=[halves(i) for i in M('wall_sink')]; fi=cells(FX+'meteor_fire.png',96,80); HX,HY=150,240; WX,WY=410,245; up=1.05; dn=5.0
    go=[dict(x0=350,x=350,at=2.0,sp=62),dict(x0=490,x=490,at=2.5,sp=66),dict(x0=420,x=420,at=3.1,sp=64),dict(x0=555,x=555,at=9.0,sp=66)]
    def sc(s,t):
        on=ease((t-up)/.3)*(1-ease((t-dn)/.6)); s.dark(.36*ease((t-.4)/.5)*(1-ease((t-dn)/.7))); s.light(WX,WY-10,310,(255,140,40),(1.15+.2*math.sin(t*19))*on)
        if .45<t<up+.1:
            k=ease((t-.45)/.55); a=ImageDraw.Draw(s.f); w=128*k
            for j,c in ((5,(120,40,10,255)),(3,(255,140,40,255)),(1,(255,240,190,255))): a.line((WX-w,WY-6,WX+w,WY-6),fill=c,width=j)
            s.spray(t,WX+s.r.choice([-1,1])*w,WY-6,5,60,[(255,170,60),(255,230,150),(110,180,255)],.6,up=70)
        T=[]
        for i,g in enumerate(go):
            hit=g['at']; y0=WY-104; k=smooth((t-hit+1.1)/1.1); y=y0+(WY-20-y0)*k if t<hit else WY-20+min(10,(t-hit)*20); x=g['x0']-8*k; d=hit+.55
            def dr(g=g,x=x,y=y,hit=hit,d=d):
                b=dict(g,x=x,y=y,walk=t>hit-1.1,dies=d,flash=[hit,hit+.25],lie=1.2); s.gob(b,t,((1.4,.7,.35),(70,20,0)) if t>hit else None)
                if hit<t<d+1.0: s.spray(t,x,y-26,3,26,[(255,170,60),(255,90,30),(70,50,50)],.7,up=70)
            T.append((y,dr))
        q=t-up; im=None
        if q>=0: im=si[max(0,8-int(q*13))] if q<8/13 else (ani(lo,t,11,True) if t<dn else (si[int((t-dn)*11)] if (t-dn)*11<9 else None))
        def w():
            if im is not None:
                for j,X in enumerate((-78,-40,0,40,78)): s.put(alpha(ani(fi,t+j*.17,12,True),ease((t-up-.3)/.3)*(1-ease((t-dn)/.4))),WX+X,WY-2-(6 if j%2 else 0))
            s.put(im,WX,WY+18)
            if im is not None and q>.7 and t<dn:
                for sx in (-1,1):
                    if int(t*2.2+(sx>0))%2==0:
                        for _ in range(5): s.parts.append([t,WX+sx*66,WY-66,-sx*s.r.uniform(80,190),s.r.uniform(-10,60),0,s.r.choice([(255,240,190),(255,170,60),(255,100,30)]),.55,s.r.choice([2,3,4])])
                if s.r.random()<.9: s.parts.append([t,WX+s.r.uniform(-110,110),WY-20,s.r.uniform(-10,10),-s.r.uniform(60,140),0,s.r.choice([(255,200,90),(255,120,40),(120,190,255)]),1.0,2])
        order(s,T+[(WY,w),(HY,lambda:s.hero(H,HX,HY,t,'channel',.3,fps=7,hold=.5))]); s.hands(HX,HY,t,.4,1.2,(1.2,.6,.25))
        s.flash((255,220,150),.35 if 0<=q<.07 else 0); s.shake(5*(1-q/.5) if 0<q<.5 else 0); s.draw_parts(t)
    return Film(seconds=6.0),sc,('WALL OF FIRE','Archmage  ·  Level 35',IH('ic_wall')),(.9,1.3,2.2,2.8,3.7,5.3)
def draw_beam(s,t,x0,x1,y,k):
    """Layers of light that flow to the right, with letters and two golden ribbons."""
    w=int(x1-x0); 
    if w<4: return
    xs=np.arange(w); yy=np.arange(-44,45)[:,None]
    n=np.sin(xs*.09-t*34)*2.0+np.sin(xs*.037-t*21)*2.6+np.sin(xs*.21-t*52)*1.1; f=np.clip(xs/26,.25,1); R=(21*k*f)[None]+n[None]*k; d=np.abs(yy)
    o=np.zeros((89,w,4),'uint8')
    for r,c in ((1.42,(44,18,120,150)),(1.18,(96,50,230,235)),(.96,(60,130,255,255)),(.72,(130,205,255,255)),(.47,(255,255,255,255))): o[d<=R*r]=c
    st=((xs[None]*1.0-t*620+yy*9)%97<16)&(d<=R*.9)&(d>R*.5); o[st]=(220,242,255,255)
    im=Image.fromarray(o); a=ImageDraw.Draw(im)
    for i in range(9):
        X=(i*83+t*430)%(w+60)-30; Y=44+math.sin(i*2.1)*9*k; b=RUNE[i%len(RUNE)]
        for u,v,p,q in b: a.line((X+u*2.2,Y-7+v*2.2,X+p*2.2,Y-7+q*2.2),fill=(196,132,30,255),width=2)
    back=Image.new('RGBA',im.size); front=Image.new('RGBA',im.size); ab,af=ImageDraw.Draw(back),ImageDraw.Draw(front)
    for ph in (0,math.pi):
        P=[(x,44+math.sin(x*.05-t*13+ph)*33*k*min(1,x/40),math.cos(x*.05-t*13+ph)) for x in range(0,w,3)]
        for (xa,ya,z),(xb,yb,_) in zip(P,P[1:]):
            q=af if z>0 else ab
            for wd,c in ((6,(92,50,12,255)),(4,(240,170,60,255)),(1,(255,246,200,255))): q.line((xa,ya,xb,yb),fill=c,width=wd)
    for q in (back,im,front): s.f.alpha_composite(q.crop((max(0,-int(x0)),0,w,89)),(max(0,int(x0)),int(y)-44))
RUNE=[[(1,0,1,6),(1,0,4,2),(1,3,4,5)],[(0,0,4,6),(4,0,0,6)],[(2,0,2,6),(0,2,4,2),(0,2,2,0)],[(0,0,0,6),(4,0,4,6),(0,2,4,4)],[(2,0,0,3),(0,3,2,6),(2,0,4,3),(4,3,2,6)]]
def beam():
    H=hero('archmage_girl'); ri=one(L50+'ring_5.png'); ri=ri.crop(ri.getbbox()); nv=M('nova'); HX,HY=120,225; y=HY-46; t0,t1=1.35,4.5
    go=gobs((330,y+40,dict(dies=3.0,fly=120)),(420,y+44,dict(dies=3.8,fly=110)),(505,y+36,dict(dies=4.4,fly=90)),(440,y-48,{}),(560,y+96,{})); 
    for g in go[:3]: g['flash']=[t0+.1+i*.3 for i in range(12) if t0+i*.3<g['dies']]; g['x0']=g['x']
    done=set()
    def sc(s,t):
        on=ease((t-t0)/.12)*(1-ease((t-t1)/.25)); s.dark(.5*ease((t-.4)/.6)*(1-ease((t-t1)/.6)))
        ch=ease((t-.4)/.9); lx=HX+62
        if ch>0 and t<t1+.4: s.light(lx,y,170*ch+90*on,(120,170,255),1.0*ch*(1-ease((t-t1)/.4)))
        if on>0:
            for xx in range(200,641,110): s.light(xx,y,150,(110,150,255),.75*on+.1*math.sin(t*31+xx))
        T=[]
        for g in go[:3]:
            if t>t0 and t<g['dies']: g['x']=g['x0']+(t-t0)*16; g['shake']=round(math.sin(t*55+g['x0'])*2)
            else: g['shake']=0
            T.append((g['y'],lambda g=g:s.gob(g,t,((.75,.85,1.35),(24,40,80)) if t>t0+.1 else None)))
        for g in go[3:]: g['walk']=t>1.5; g['x']+=(.35 if t>1.5 else 0); T.append((g['y'],lambda g=g:s.gob(g,t)))
        T.append((HY-1,lambda:s.hero(H,HX,HY,t,'throw',.35,fps=6) if t<.95 else s.hero(H,HX,HY,t,'throw',t-(3.0+(int(t*6)%2))/6 if t<t1 else t1-.7,fps=6)))
        order(s,T)
        for i,(dx,sc_) in enumerate(((0,.62),(26,.86),(56,1.1))):
            a=smooth((t-.45-i*.22)/.3)*(1-ease((t-t1-.1*i)/.3))
            if a>0: s.mid(alpha(scale(ri,sc_*(.5+.5*a)*(1+.03*math.sin(t*17+i))),a),lx+dx,y)
        if .45<t<t0:
            for _ in range(5): a=s.r.uniform(0,6.28); r=s.r.uniform(50,95); s.parts.append([t,lx+math.cos(a)*r,y+math.sin(a)*r,-math.cos(a)*r*2.2,-math.sin(a)*r*2.2,0,s.r.choice([(255,220,130),(130,200,255),(255,255,255)]),.42,2])
            star4(s,lx,y,30*ch+3*math.sin(t*40),t*5,STAR)
        if on>0:
            draw_beam(s,t,lx+10,640,y,on*(1+.09*math.sin(t*41))); star4(s,lx+10,y,46+5*math.sin(t*50),t*7,STAR)
            for g in go[:3]:
                if t<g['dies']: star4(s,g['x']-12,y+s.r.uniform(-4,4),30+s.r.uniform(-5,9),t*9+g['x0'],STAR); s.spray(t,g['x'],y,5,230,[(255,220,130),(130,200,255),(255,255,255)],.45)
            s.spray(t,s.r.uniform(200,640),y,3,90,[(255,220,130),(130,200,255),(190,130,255)],.7); s.shake(2.4)
        for i,g in enumerate(go[:3]):
            q=t-g['dies']; im=ani(nv,q,15) if q>=0 else None
            if im: s.mid(im,g['x'],y); s.light(g['x'],y,200,(140,190,255),1-ease(q/.4))
        q=t-t0; im=ani(nv,q,15) if q>=0 else None
        if im: s.mid(im,lx+20,y)
        s.flash((225,238,255),.6 if 0<=q<.07 else 0); s.shake(7*(1-q/.4) if 0<q<.4 else 0); s.draw_parts(t)
    return Film(seconds=5.8),sc,('ARCANE BEAM','Archmage  ·  Level 40',IH('ic_beam')),(.8,1.25,1.42,2.3,3.1,4.0)
def corpse():
    H=hero('necromancer_girl'); BU=M('burst'); st=one(L50+'stain_3.png'); SHD=L('shards'); HX,HY=130,225; D=[(370,170,1.9),(500,245,2.35)]
    go=gobs((370,170,dict(dies=-9,lie=10.95)),(500,245,dict(dies=-9,lie=11.4)),(318,205,dict(dies=1.98,fly=-50)),(432,150,dict(dies=1.98,fly=50)),(425,250,dict(dies=2.43,fly=-46)),(570,215,dict(dies=2.43,fly=40)),(556,282,dict(dies=2.43,fly=36))); done=set()
    for g in go[2:]: g['walk']=True; g['x1']=g['x']
    def sc(s,t):
        s.dark(.42*ease((t-.4)/.5)*(1-ease((t-3.7)/.6)))
        for x,y,a in D:
            if t>=a: s.mid(alpha(st,ease((t-a)/.15)*(1-ease((t-4.6)/.5))),x,y); s.light(x,y,230,(150,255,150),.35*(1-ease((t-4)/.6)))
            else: s.light(x,y-8,60+90*ease((t-.8)/(a-.8)),(170,110,255),1.3*ease((t-.7)/.4)); circle(s,'soul_circle',x,y,t,.7,a-.1,.9)
        T=[]
        for i,g in enumerate(go):
            if i<2:
                a=D[i][2]
                if t>=a: continue
                k=ease((t-.8)/(a-.8)); g['shake']=0
                def dr(g=g,k=k):
                    b=dict(g); b['x']+=round(math.sin(t*60)*3*k); b['y']-=round(5*k); s.gob(dict(b,lie=99),t,((1-.3*k,1,1+.3*k),(70*k,60*k,110*k)))
                    if k>0: s.spray(t,g['x']+s.r.uniform(-24,24),g['y'],2,14,[(180,90,255),(170,255,170)],.6,up=80)
                T.append((g['y'],dr))
            else:
                if t<g['dies']: g['x']=g['x1']-min(1,t/1.8)*0+ (1-min(1,t/1.8))*26
                T.append((g['y'],lambda g=g:s.gob(g,t)))
        order(s,T+[(HY,lambda:s.hero(H,HX,HY,t,'channel',.3,fps=7,hold=.8))])
        for i,(x,y,a) in enumerate(D):
            q=t-a
            if q<0: continue
            if i not in done: done.add(i); s.spray(t,x,y-20,90,330,[(236,226,200),(180,90,255),(170,255,170),(120,16,24)],1.2,up=170,g=520,size=3)
            if q<.42: s.ring(x,y,20+q*520,(236,210,255,255),4); s.ring(x,y,10+q*470,(150,255,150,255),2)
            im=ani(SHD,q,15); s.mid(im and scale(im,1.5),x,y-30)
            im=ani(BU,q,15); s.put(im and scale(im,1.0+.1*ease(q/.2)),x,y+16); s.light(x,y-40,320,(190,120,255),1.5*(1-ease(q/.9))); s.shake(9*(1-q/.5) if q<.5 else 0); s.flash((226,200,255),.6 if q<.07 else 0)
        book(s,HX-6,HY,t,.1,2.7); s.draw_parts(t)
    return Film(seconds=5.2),sc,('CORPSE EXPLOSION','Necromancer  ·  Level 35',IH('ic_burst')),(.6,1.6,1.98,2.45,2.8,3.6)
def wraith():
    H=hero('necromancer_boy'); FL=M('wr_fly_east')[1:]; AT=M('wr_attack_east'); FS=M('wr_fly_south')[1:]; ME=M('wr_melt'); HX,HY=120,220; t0,t1=1.0,5.4
    go=gobs((290,205,dict(dies=2.32,fly=34)),(400,250,dict(dies=3.22,fly=30)),(500,190,dict(dies=4.12,fly=30))); sl=[2.1,3.0,3.9]; done=set(); WP=[(1.75,HX,HY),(2.15,255,212),(2.6,290,215),(3.05,365,250),(3.5,410,245),(3.95,470,196),(4.4,520,196),(5.0,560,220)]
    def pos(t):
        if t<=WP[0][0]: return WP[0][1:]
        for (a,x,y),(b,u,v) in zip(WP,WP[1:]):
            if t<b: k=smooth((t-a)/(b-a)); return x+(u-x)*k,y+(v-y)*k
        return WP[-1][1:]
    def form(t):
        for a in sl:
            if 0<=t-a<8/13: return AT[int((t-a)*13)]
        return ani(FL,t,10,True) if t>1.75 else ani(FS,t,10,True)
    def sc(s,t):
        s.dark(.5*ease((t-.5)/.6)*(1-ease((t-t1)/.5))); x,y=pos(t); on=t0+.35<t<t1
        if on: s.light(x,y-40,220,(150,255,140),.85+.12*math.sin(t*13)); s.light(x,y-30,300,(140,80,255),.5)
        for g in go: g['walk']=1.6<t<g['dies'] and not any(0<=t-a<.6 for a in sl); g['flash']=[g['dies']-.1]
        def me():
            if t<t0 or t>=t1: 
                if t<t0+.05 or t>t1: s.hero(H,x if t>=t1 else HX,y if t>=t1 else HY,t,'raise',.3,fps=6)
                return
            by=y-10+round(4*math.sin(t*4)); s.shadow(x,y+4,52)
            if on:
                for e in (5,4,3,2,1):
                    if t-e*.07>1.75: X,Y=pos(t-e*.07); 
                    else: continue
                    if abs(X-x)+abs(Y-y)>4: s.put(tint(alpha(form(t-e*.07),.30-.045*e),(.8,1.1,1.0),(20,40,40)),X,Y+18+round(4*math.sin((t-e*.07)*4)))
                s.put(alpha(form(t),ease((t-t0-.35)/.25)),x,by+28)
            for _ in range(4): s.parts.append([t,x+s.r.uniform(-34,24),y-s.r.uniform(-4,30),s.r.uniform(-40,0),-s.r.uniform(4,44),0,s.r.choice([(44,32,64),(66,44,96),(28,24,40),(28,24,40),(120,200,120)]),.8,s.r.choice([2,2,3])])
        order(s,[(g['y'],lambda g=g:s.gob(g,t)) for g in go]+[(y+60,me)])
        for i,(cx,cy,a) in enumerate(((HX,HY,t0),(560,220,t1))):
            q=t-a
            if -.5<q<.6:
                for _ in range(16): an=s.r.uniform(0,6.28); r=s.r.uniform(20,60)*(1 if q<0 else .3); s.parts.append([t,cx+math.cos(an)*r,cy-34+math.sin(an)*r*1.2,-math.sin(an)*90,math.cos(an)*70-30,0,s.r.choice([(44,32,64),(70,40,110),(24,20,36),(110,50,170),(24,20,36)]),.7,s.r.choice([2,3,3,4])])
            if q>=0 and i not in done: done.add(i); s.spray(t,cx,cy-34,70,240,[(150,60,230),(150,255,140),(44,32,64)],.9,up=30,size=2)
            if 0<=q<.4: s.ring(cx,cy,20+q*420,(170,255,160,255),3)
            s.flash((190,255,190),.45 if 0<=q<.06 else 0); s.shake(5*(1-q/.35) if 0<q<.35 else 0)
        for i,g in enumerate(go):
            q=t-g['dies']+.02
            if q>=0:
                if i+9 not in done: done.add(i+9); s.spray(t,g['x'],g['y']-34,44,240,[(210,255,190),(150,255,140),(150,60,230)],.7)
                s.shake(4*(1-q/.2) if q<.2 else 0)
                if .15<q<1.1:  # the soul flies to the wraith
                    k=smooth((q-.15)/.95); X=g['x']+30+(x-g['x']-30)*k; Y=g['y']-30-50*math.sin(k*3.14)+(y-g['y']-10)*k; s.light(X,Y,60,(150,255,140),1); orb(s,X,Y,t,((40,120,60,255),(150,255,150,255),(240,255,235,255)),6); s.spray(t,X,Y,3,20,[(150,255,150),(230,255,220)],.5)
        book(s,HX-6,HY,t,.1,.9); s.draw_parts(t)
    return Film(seconds=6.4),sc,('WRAITH FORM','Necromancer  ·  Level 40',IH('ic_wraith')),(.9,1.6,2.32,2.7,3.25,4.15)
def pale(im):
    a=np.array(im).astype(int); m=(a[...,1]>190)&(a[...,2]<140)&(a[...,0]>120); a[m,0]=a[m,0]*.62; a[m,2]=150; return Image.fromarray(a.clip(0,255).astype('uint8'))
def castframes(who): return seq(L50+'an_cast_%s_east'%who)
def starfall():
    H=hero('archmage_girl'); CA=castframes('archmage_girl'); GA=M('gate_loop'); ST=M('star_loop'); SU=M('sun_loop'); CO=M('cosmo_loop'); BL=M('blast'); NV=M('nova'); MB=cells(FX+'meteor_blast.png',256,256); cr=one(FX+'meteor_crater.png'); fi=cells(FX+'meteor_fire.png',96,80)
    HX,HY=170,330; GX,GY=440,118; SX,SY=620,320; sun0,sun1=4.0,4.95; P=[(470,235),(760,250),(560,395),(810,390),(640,205),(430,345)]; at=[2.0+i*.27 for i in range(6)]; done=set()
    go=gobs(*[(x,y,dict(dies=a+.44,fly=f)) for (x,y),a,f in zip(P,at,(-40,40,-30,40,20,-40))],(585,300,dict(dies=sun1+.03,fly=-60)),(665,330,dict(dies=sun1+.03,fly=60)),(612,360,dict(dies=sun1+.03,fly=-20)),(700,275,dict(dies=sun1+.03,fly=70)))
    LINES=[(-150,-60),(-105,-92),(-40,-70),(30,-98),(96,-66),(150,-84),(196,-30),(168,44),(-172,26),(-216,-20)]
    def sc(s,t):
        go_=ease((t-.9)/.5)*(1-ease((t-6.6)/.6)); s.dark(.66*go_,(1,.93,.66))
        # the night opens: stars and constellation lines
        r=random.Random(5); a=ImageDraw.Draw(s.f)
        for i in range(90):
            x,y=r.uniform(0,960),r.uniform(0,250); k=go_*(1-y/330)*(.55+.45*math.sin(t*5+i*2))
            if k>.25: a.rectangle((x,y,x+(i%7==0)+(k>.7),y+(i%7==0)+(k>.7)),fill=((255,236,190,255),(160,200,255,255),(210,170,255,255))[i%3])
        if t>1.2 and go_>0:
            n=ease((t-1.2)/.9)*(len(LINES)-1)
            for i,((x,y),(u,v)) in enumerate(zip(LINES,LINES[1:])):
                k=ease(n-i)
                if k>0: a.line((GX+x*1.25,GY+y,GX+(x+(u-x)*k)*1.25,GY+y+(v-y)*k),fill=(110,150,235,255)); star4(s,GX+x*1.25,GY+y,6+2*math.sin(t*6+i),0,STAR)
        g=smooth((t-.9)/.7)*(1-ease((t-6.5)/.5))
        if g>.03: s.light(GX,GY,330*g,(150,150,255),1.0*g); s.mid(scale(GA[[0,1,5,6,7,8,7,6,5,1][int(t*8)%10]],g*1.02),GX+2,GY+2)
        q=t-sun1
        # marks on the ground
        for i,((x,y),b) in enumerate(zip(P,at)):
            h=t-b-.42
            if h<0 and t>b-.55: circle(s,'star_circle',x,y,t,b-.55,b+.42,.5)
            if h>=0 and t<6.6: s.put(alpha(scale(cr,.62),1-ease((t-6.0)/.6)),x,y+50)
        if t>sun0-.9: circle(s,'star_circle',SX,SY,t,sun0-.9,sun1,1.35)
        if q>=0: k=1-ease((q-1.9)/.6); im=CO[[0,1,2,3,6,7,8][int(t*8)%7]]; s.mid(alpha(im,k*ease(q/.1)),SX,SY); s.light(SX,SY,330,(110,130,255),1.0*k)
        lift=round(12*smooth((t-1.0)/.5)*(1-smooth((t-4.7)/.25))+2*math.sin(t*4)*(1<t<4.6))
        def me():
            s.shadow(HX,HY,40); i=0 if t<.35 else 1 if t<.6 else 2 if t<.95 else (3+int(t*5)%3 if t<4.7 else 6 if t<5.05 else 7 if t<5.8 else 8 if t<6.1 else -1); s.put(CA[i] if i>0 else ani(H['idle'],t,6,True),HX,HY+24-lift)
        if .3<t<5.2: s.light(HX,HY-50,150,(150,190,255),.9)
        order(s,[(v['y'],lambda v=v:s.gob(v,t)) for v in go]+[(HY,me)])
        if 1<t<4.7:
            for hx in (-6,20): star4(s,HX+hx,HY-100-lift,11+2*math.sin(t*23),t*5,STAR)
            s.spray(t,HX+s.r.uniform(-30,30),HY,2,10,[(255,220,130),(130,190,255)],.9,up=120)
        for i,((x,y),b) in enumerate(zip(P,at)):
            k=(t-b)/.42; f=x<GX+20
            if 0<=k<1:
                X=GX+(x-GX)*k; Y=GY+(y-34-GY)*k; im=ani(ST,t+i*.1,14,True); im=im.transpose(Image.FLIP_LEFT_RIGHT) if f else im; d=-1 if f else 1; s.light(x,y,160,(255,220,140),k)
                s.mid(im,X-26*d,Y-34); s.spray(t,X,Y,6,50,[(255,214,110),(110,180,255),(190,120,255)],.7)
            h=t-b-.42
            if h>=0:
                if i not in done: done.add(i); s.spray(t,x,y,40,240,[(255,214,110),(110,180,255),(255,255,255),(60,50,60)],.9,up=130,g=520)
                im=ani(MB,h,18); s.put(im and scale(im,.62),x,y+60); im=ani(NV,h,16); s.mid(im,x,y-24); s.light(x,y,220,(160,180,255),1.2*(1-ease(h/.5))); s.shake(4*(1-h/.25) if h<.25 else 0)
                if h>.25 and t<6.5: s.put(alpha(ani(fi,t+i*.2,12,True),1-ease((t-5.9)/.6)),x,y+12)
        k=(t-sun0)/(sun1-sun0)
        if 0<=k<1:
            e=k**1.7; X=GX+(SX-GX-40)*e; Y=GY+(SY-70-GY)*e; z=round((.28+.92*e)*20)/20; s.light(SX,SY,420,(255,190,90),1.3*e); s.mid(scale(ani(SU,t,14,True),z),X-34*z,Y-34*z); s.spray(t,X,Y,10,120,[(255,214,110),(255,140,50),(110,180,255)],.8); s.shake(3.5*e)
        if q>=0:
            if 99 not in done: done.add(99); s.spray(t,SX,SY,220,520,[(255,214,110),(110,180,255),(255,255,255),(190,120,255),(50,40,60)],1.6,up=260,g=520,size=3)
            for m,c,w in ((900,(255,250,225,255),6),(780,(255,190,90,255),4),(680,(120,170,255,255),4),(560,(180,110,255,255),3)):
                if q<.75: s.ring(SX,SY,30+q*m,c,w)
            im=ani(MB[:7],q-.12,13); s.put(im and scale(im,1.5),SX,SY+140); im=ani([BL[0]]*5+BL[1:],q,12); s.put(im and scale(im,(1.1+.5*smooth(q/.35))),SX,SY+78); im=ani(NV,q-.1,12); s.mid(im and scale(im,2),SX,SY-30)
            s.light(SX,SY,700,(255,210,140),1.8*(1-ease(q/.9))); s.flash((255,250,232),.86 if q<.1 else .5*(1-(q-.1)/.3) if q<.4 else 0); s.shake(13*(1-q/.9) if q<.9 else 0)
            if .5<q<2.4: s.spray(t,SX+s.r.uniform(-110,110),SY+s.r.uniform(-40,40),2,8,[(120,170,255),(255,220,130),(190,120,255)],1.2,up=80)
        s.draw_parts(t)
    return Film(960,540,150,90,7.8),sc,('STARFALL','Archmage  ·  Level 50 ultimate',IH('ic_starfall')),(.8,1.7,2.6,3.6,4.75,5.0,5.25,5.7,6.3)
def army():
    H=hero('necromancer_boy'); CA=castframes('necromancer_boy'); cl=M('crypt_sink'); sk=SK(); C={k:M('co_%s_east'%k) for k in ('idle','walk','attack')}; C['rise']=M('co_sink')[::-1]; Lh={k:M('li_%s_east'%k) for k in ('idle','walk','attack')}; Lh['rise']=M('li_sink')[::-1]; Lh['attack']=[pale(i) for i in Lh['attack']]; gr=cells(FX+'grave.png',160,160); SHD=L('shards'); BU=M('burst')
    HX,HY=120,335; CX_,CY=300,262; up=1.3; dn=7.7; done=set(); skull=scale(BU[8],.3)
    KN=[(520,235,2.6),(560,300,2.85),(505,395,3.1),(590,360,3.35),(600,200,3.6),(545,440,3.85)]
    go=gobs((585,235,dict(dies=4.55)),(628,300,dict(dies=4.9)),(572,395,dict(dies=5.0)),(765,300,dict(dies=5.92,fly=70)),(700,262,dict(dies=5.92,fly=60)),(715,378,dict(dies=5.92,fly=50)),(790,362,dict(dies=5.92,fly=80)),(660,196,dict(dies=5.4)),(800,215,dict(dies=6.55,fly=40)),(620,440,dict(dies=5.5)),(850,300,dict(dies=7.0,fly=40)))
    for g in go: g['flash']=[g['dies']-.12]
    CO0,CO1,COX,COY=2.7,4.3,410,350
    def sc(s,t):
        on=ease((t-.7)/.7)*(1-ease((t-8.2)/.6)); s.dark(.55*on,(.95,1,.82)); s.light(CX_,CY-60,360,(140,255,150),(.8+.12*math.sin(t*7))*ease((t-up)/.8)*(1-ease((t-dn)/.6))); s.light(CX_,CY,430,(150,80,255),.7*on)
        r=random.Random(9); a=ImageDraw.Draw(s.f)
        q=t-.75  # cracks run from the hand to the gate
        if q>0 and t<8.4:
            for j in range(9):
                x,y=HX+26,HY; an=-.42+(j-4)*.17; n=int(ease(q/.6)*(16 if j in(3,4,5) else 9)); P=[(x,y)]
                for i in range(n): an+=r.uniform(-.35,.35)*.6; x+=math.cos(an)*14; y+=math.sin(an)*9; P.append((x,y))
                if len(P)>1:
                    for w,c in ((5,(18,10,26,255)),(3,(110,50,190,255)),(1,(200,255,190,255))): a.line(P,fill=c,width=w)
        circle(s,'soul_circle',CX_,CY-4,t,.8,dn+.3,2.0)
        for x,y,b in ((COX,COY,CO0),(478,212,3.3)): circle(s,'soul_circle',x,y,t,b-.4,b+1.4,1.25 if x==COX else .9)
        T=[]; qg=t-up
        def crypt(q=qg):
            if q<0: return
            im=cl[max(0,8-int(q*8))] if q<1 else (cl[[0,1,2,3,2,1][int(t*6)%6]] if t<dn else (cl[int((t-dn)*9)] if (t-dn)*9<9 else None)); s.put(im,CX_,CY+6)
            if q<1.1 or 0<t-dn<.9: s.shake(4); s.spray(t,CX_+s.r.uniform(-120,120),CY,8,60,[(70,56,50),(110,96,80),(40,32,36)],.8,up=130,g=420,size=3)
            elif t<dn:
                s.spray(t,CX_+s.r.uniform(-36,36),CY-30,3,30,[(150,255,150),(220,255,200),(170,100,255)],1.1,up=90)
                for i in range(3):  # souls that stream out of the doors
                    k=(t*.55+i*.33)%1; X=CX_+k*260*(1 if i!=1 else .5)+math.sin(k*9+i)*22; Y=CY-60-k*120+math.cos(k*8+i)*12; s.mid(alpha(skull,math.sin(k*math.pi)*.75),X,Y)
        T.append((CY-2,crypt))
        for i,(x,y,b) in enumerate(KN):
            w=t-b
            if w<0: continue
            k=ease(w/1.35); X=CX_+(x-CX_)*k; Y=CY+12+(y-CY-12)*k; hold=t-(b+1.35)
            def kn(X=X,Y=Y,hold=hold,w=w,i=i):
                s.shadow(X,Y,44); im=ani(sk['walk'],w,12,True) if hold<0 else (ani(sk['atk'],hold%1.5,10) if t<6.6 and hold<2.2 else None) or ani(sk['idle'],t+i,8,True); f=ease(w/.3); s.put(alpha(im,f),X,Y+14)
            T.append((Y,kn))
        w=t-CO0
        if w>=0:
            X=COX+smooth((t-CO1)/1.0)*225; hit=5.9; at_=hit-5/9
            def co():
                s.shadow(X,COY,120 if w>.9 else 60)
                im=C['rise'][int(w*8)] if w<9/8 else (C['walk'][2+int(t*8)%7] if CO1<t<at_ else (C['attack'][min(8,int((t-at_)*9))] if at_<=t<at_+1.1 else (C['attack'][min(8,int((t-6.95)*9))] if 6.95<=t<8.05 else ani(C['idle'],t,7,True)))); s.put(im,X,COY+14)
                if w<1.2: s.spray(t,X+s.r.uniform(-60,60),COY,8,60,[(70,56,50),(170,100,255),(40,32,36)],.8,up=140,g=420,size=3); s.shake(3)
                if CO1<t<at_ and int(t*8)%4==0: s.shake(2.5)
            T.append((COY,co)); s.light(X,COY-60,170,(170,90,255),.8*ease(w))
            for hh in (hit,6.95+5/9):
                q2=t-hh
                if 0<=q2<1.2:
                    ix,iy=X+72,COY+4
                    if hh not in done: done.add(hh); s.spray(t,ix,iy,130,430,[(236,226,200),(170,100,255),(90,74,64),(150,255,150)],1.2,up=200,g=560,size=3)
                    if q2<.6: 
                        for m,c,wd in ((620,(236,220,255,255),5),(520,(170,100,255,255),4),(400,(150,255,150,255),3)): s.ring(ix,iy,16+q2*m,c,wd)
                    im=ani(SHD,q2,13); s.mid(im and scale(im,1.6),ix,iy-24); s.light(ix,iy,380,(190,130,255),1.4*(1-ease(q2/.6))); s.flash((230,205,255),.45 if q2<.06 else 0); s.shake(10*(1-q2/.6) if q2<.6 else 0)
        w2=t-3.3; lx,ly=478,212
        if w2>=0:
            sh=[5.9,7.0-.62]
            def li():
                s.shadow(lx,ly,44); a0=None
                for h in (5.35,6.35):
                    if 0<=t-h<1: a0=Lh['attack'][min(8,int((t-h)*9))]
                s.put(Lh['rise'][int(w2*9)] if w2<1 else a0 or ani(Lh['idle'],t,7,True),lx,ly+14)
            T.append((ly,li))
            for h,tx,ty in ((5.95,800,180),(6.4+.55,850,262)):
                k=(t-h)/.55 if h<6 else (t-6.45)/.5; hitt=h+.55 if h<6 else 6.95
                if 0<=k<1: X2=lx+40+(tx-lx-40)*k; Y2=ly-70+(ty-ly+70)*k-math.sin(k*3.14)*26; s.light(X2,Y2,110,(150,255,140),1.1); T.append((999,lambda X2=X2,Y2=Y2:s.mid(skull,X2,Y2))); s.spray(t,X2,Y2,7,40,[(150,255,140),(226,255,210),(170,100,255)],.7)
                q3=t-hitt
                if 0<=q3<1.1:
                    im=ani(BU,q3,16); T.append((998,lambda im=im,tx=tx,ty=ty:s.put(im and scale(im,.7),tx,ty+44))); s.light(tx,ty,200,(150,255,140),1.2*(1-ease(q3/.6)))
        def me():
            s.shadow(HX,HY,40); i=0 if t<.45 else (1 if t<.75 else 2+int(t*4)%3 if t<2.0 else 5 if t<2.25 else 6 if t<2.5 else 7+int(t*3)%2 if t<4.4 else -1); s.put(CA[i] if i>0 else ani(H['idle'],t,6,True),HX,HY+24)
        q=t-.5
        if 0<=q<.5: s.ring(HX+30,HY,8+q*300,(200,255,190,255),3); s.shake(5*(1-q*2)); s.flash((200,150,255),.4 if q<.06 else 0)
        if t<4.4: s.light(HX+26,HY,170,(170,100,255),1.0*ease(q/.2)*(1-ease((t-4)/.4)))
        order(s,T+[(v['y'],lambda v=v:s.gob(v,t)) for v in go]+[(HY,me)]); book(s,HX-96,HY-6,t,.05,4.4); s.draw_parts(t)
    return Film(960,540,150,90,9.0),sc,('ARMY OF THE DEAD','Necromancer  ·  Level 50 ultimate',IH('ic_army')),(.7,1.8,2.5,3.2,4.2,5.5,5.95,6.6,7.6)
if __name__=='__main__':
    for n in sys.argv[1:]:
        f,sc,l,p=globals()[n](); f.render(n,sc,l,p)
