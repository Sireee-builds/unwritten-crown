"""Cuts the stone walls out of their drawings: kept for the kingdom, not used in the game yet.

    python3 -I tools/kingdom_walls.py   writes p_gate, p_tower, p_wallall and p_side beside them
"""
from PIL import Image
import numpy as np
from collections import deque
import os
W=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'hero_source','kingdom_walls','')
def key(name, seeds, tol=30):
    a=np.array(Image.open(W+name).convert('RGB')).astype(int); h,w=a.shape[:2]
    out=np.zeros((h,w),bool); q=deque()
    for x,y in seeds: out[y,x]=True; q.append((x,y))
    while q:
        x,y=q.popleft()
        for i,j in ((1,0),(-1,0),(0,1),(0,-1)):
            u,v=x+i,y+j
            if 0<=u<w and 0<=v<h and not out[v,u]:
                c=a[v,u]
                if abs(c-a[y,x]).sum()<tol and c[0]-c[1]>45 and c[0]>125 and c[2]-c[1]>-10: out[v,u]=True; q.append((u,v))
    r=np.dstack([a,np.where(out,0,255)]).astype(np.uint8)
    # reddish fringe next to the cut turns into outline
    al=r[...,3]>0; near=np.zeros_like(al); near[1:]|=~al[:-1]; near[:-1]|=~al[1:]; near[:,1:]|=~al[:,:-1]; near[:,:-1]|=~al[:,1:]
    f=al&near&(a[...,0]-a[...,1]>35)&(a[...,2]-a[...,1]>-5)
    r[f]=(20,18,24,255); return r
def match(r, ref, keep=0.85):
    """Moves the greys of r to the colours of ref; leaves banners and ivy alone."""
    def grey(p): q=p[...,:3].astype(int); return (p[...,3]>0)&(q.max(-1)-q.min(-1)<42)&(q.max(-1)>28)
    g,h=grey(r),grey(ref); out=r.astype(float)
    lum=lambda p:p[...,:3]@[.3,.59,.11]
    la,lb=np.sort(lum(r[g].astype(float))),np.sort(lum(ref[h].astype(float)))
    l=lum(r.astype(float)); rank=np.searchsorted(la,l)/len(la); t=np.interp(rank,np.linspace(0,1,len(lb)),lb)
    order=np.argsort(lum(ref[h].astype(float))); cols=ref[h][order][:,:3].astype(float)
    # smooth colour for each brightness
    bins=np.linspace(0,255,33); mid=(bins[1:]+bins[:-1])/2; lc=lum(cols); ramp=[]
    for i in range(32):
        m=(lc>=bins[i])&(lc<bins[i+1]); ramp.append(cols[m].mean(0) if m.sum()>20 else [np.nan]*3)
    ramp=np.array(ramp)
    for c in range(3):
        ok=~np.isnan(ramp[:,c]); ramp[:,c]=np.interp(mid,mid[ok],ramp[ok,c])
    new=np.stack([np.interp(t,mid,ramp[:,c]) for c in range(3)],-1)
    out[g,:3]=out[g,:3]*(1-keep)+new[g]*keep
    return out.clip(0,255).astype(np.uint8)
def save(a,n): Image.fromarray(a).save(W+n+'.png'); print(n,a.shape)
s=key('s2.png',[(350,5),(175,250),(560,250)])
gate=s[:, 386:736]
save(gate,'p_gate')
tower=s[:,386:484].copy(); 
save(tower,'p_tower')
w=key('w2.png',[(10,5),(10,185)])
w=match(w,gate)
save(w[:, :],'p_wallall')
v=np.array(Image.open(W+'v2.png').convert('RGBA')); v[...,3]=np.where(v[...,3]>127,255,0)
save(match(v,gate,.8),'p_side')
