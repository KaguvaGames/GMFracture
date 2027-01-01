# The stone guardian of the demo: a distance field, meshed, made lighter, and packed small
import numpy as np, sys
from skimage.measure import marching_cubes
import trimesh, fast_simplification
def L(*a): return np.sqrt(sum(x*x for x in a))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def box(x,y,z,c,h,r=0.05,):
    q=[np.abs(v-cc)-(hh-r) for v,cc,hh in zip((x,y,z),c,h)]
    return L(*[np.maximum(v,0) for v in q])+np.minimum(np.maximum(np.maximum(q[0],q[1]),q[2]),0)-r
def ell(x,y,z,c,r):
    k0=L((x-c[0])/r[0],(y-c[1])/r[1],(z-c[2])/r[2]); k1=L((x-c[0])/r[0]**2,(y-c[1])/r[1]**2,(z-c[2])/r[2]**2)
    return k0*(k0-1)/np.maximum(k1,1e-6)
def cap(x,y,z,a,b,ra,rb):
    a=np.array(a,float); b=np.array(b,float); d=b-a; h=np.clip(((x-a[0])*d[0]+(y-a[1])*d[1]+(z-a[2])*d[2])/d.dot(d),0,1)
    return L(x-a[0]-d[0]*h,y-a[1]-d[1]*h,z-a[2]-d[2]*h)-(ra+(rb-ra)*h)
def sdf(x,y,z,which=False):
    m=np.abs(x); D=[]
    # feet and legs
    d=smax(box(m,y,z,(.95,-.45,.34),(.46,.95,.36),.2), (z-.62)+(-y-.2)*.42,.08)
    for k in range(3): d=smax(d,-(L(y+.55+k*.24,z-.62+k*.085)-.045),.03)
    d=smin(d,cap(m,y,z,(.92,.05,.45),(.88,.0,1.5),.42,.56),.1); d=smin(d,cap(m,y,z,(.88,0,1.5),(.85,-.02,2.35),.56,.44),.1)
    knee=smin(ell(m,y,z,(.86,-.3,2.5),(.46,.42,.5)),box(m,y,z,(.86,-.1,2.5),(.62,.2,.17),.1),.1); d=smin(d,knee,.05)
    d=np.minimum(d,cap(m,y,z,(.84,-.02,2.5),(.62,.02,4.2),.52,.78))
    D.append(d)
    # skirt of plates
    r=L(x/1.18,y/.92); a=np.arctan2(y/.92,x/1.18); rr=1.05+.36*(4.6-z)/1.7
    saw=np.abs(((a/(2*np.pi)*10)%1)-.5)*2
    rr=rr+.05*np.sqrt(np.clip(1-(1-saw)**2,0,1))-.05*(saw<.1)
    low=2.75+.28*(1-saw)
    d=smax(smax(r-rr,z-4.7,.06),low-z,.06)*.8
    for k in (3.35,3.95): d=smax(d,-(L(r-rr-.03,z-k)-.05),.03)
    D.append(d)
    D.append(smax(r-1.17,np.abs(z-4.62)-.2,.07)*.9)
    D.append(box(x,y,z,(0,-1.08,4.62),(.34,.16,.3),.08))
    # body
    d=smin(ell(x,y,z,(0,0,5.95),(1.52,1.08,1.35)),ell(x,y,z,(0,.02,4.9),(1.08,.86,.9)),.25)
    d=smin(d,cap(x,y,z,(0,-.98,5.15),(0,-1.0,6.5),.05,.1),.2)
    for k in range(3): d=smax(d,-(np.abs(z-4.95-k*.27-.25*m)-.02)-(z>5.75)*9,.02)
    d=smin(d,ell(x,y,z,(0,.05,7.0),(1.35,.72,.5)),.2)
    D.append(d)
    # shoulders: three plates
    for k,(cx,cz,s) in enumerate([(1.72,6.95,1.0),(1.9,6.55,.9),(1.97,6.15,.78)]):
        e=ell(m,y,z,(cx,0,cz),(.86*s,.98*s,.66*s)); e=smax(e,(cz-.22)-z-.25*(m-cx),.05); D.append(e)
    D.append(smax(np.abs(ell(m,y,z,(1.66,0,7.02),(.93,1.05,.74)))-.05,-(z-7.25+.45*(m-1.6)),.03)) # a rim at the neck
    # arms
    D.append(cap(m,y,z,(1.95,0,6.3),(1.9,-.45,5.1),.45,.38))
    D.append(smin(ell(m,y,z,(1.94,-.42,5.05),(.44,.48,.44)),cap(m,y,z,(1.94,-.3,5.05),(2.3,.15,5.1),.2,.05),.12))
    D.append(smin(cap(m,y,z,(1.85,-.6,5.0),(.62,-1.56,5.05),.34,.44),cap(m,y,z,(.62,-1.56,5.05),(.3,-1.72,5.08),.3,.3),.08))
    # hands on the grip
    h=ell(x,y,z,(.1,-1.86,5.24),(.44,.36,.28)); h2=ell(x,y,z,(-.08,-1.86,4.82),(.44,.36,.28))
    for k in range(4):
        h=smin(h,cap(x,y,z,(.38-k*.2,-2.13,5.38-.01*k),(.36-k*.2,-2.16,5.12),.1,.1),.03); h2=smin(h2,cap(x,y,z,(.28-k*.2,-2.13,4.96),(.26-k*.2,-2.16,4.7),.1,.1),.03)
    D+= [h,h2]
    # the sword
    w=.42*np.clip((z-.02)/.75,0,1)**.8+.02; yy=np.abs(y+1.86)
    b=smax(np.abs(x)/w*.13+yy-.2, np.abs(z-2.2)-2.2,.02)*.72; b=smax(b,np.abs(x)-w,.03); b=smax(b,-(L(x,yy-.24)-.12)-(z<1.2)*9,.03)
    D.append(b)
    D.append(smin(box(x,y,z,(0,-1.86,4.38),(.95,.17,.13),.08),ell(m,y,z,(1.02,-1.86,4.42),(.24,.2,.24)),.12))
    D.append(cap(x,y,z,(0,-1.86,4.3),(0,-1.86,5.6),.15,.15)); D.append(ell(x,y,z,(0,-1.86,5.78),(.3,.26,.3)))
    # helmet
    zz=z-8.05; r=L(x/.96,(y+.05)/1.08)
    prof=.78-.05*zz; d=smax(r-prof,np.abs(zz+.1)-.92,.12)*.95
    d=smin(d,ell(x,y,z,(0,-.05,8.72),(.76,.84,.55)),.1)
    d=smin(d,cap(x,y,z,(0,-.86,7.35),(0,-.9,8.7),.06,.09),.14)
    d=smin(d,box(x,y,z,(0,-.5,8.5),(.8,.42,.07),.05),.06)
    slit=box(m,y,z,(.37,-.85,8.28),(.27,.5,.075),.02); d=smax(d,-slit,.03)
    for k in range(3): d=smax(d,-box(m,y,z,(.25+k*.14,-.85,7.68+.06*k),(.035,.5,.2-.03*k),.02),.02)
    D.append(d); D.append(cap(x,y,z,(0,0,6.9),(0,0,7.6),.72,.6)); D.append(smax(L(r-.84,(zz+.88))-.13,-9-z,.01))
    # crest
    q=L(y-.12,z-8.75); aa=np.arctan2(z-8.75,y-.12)
    c=smax(np.abs(x)-.13+.05*np.abs(np.sin(aa*11)),q-1.18-.05*np.sin(aa*11),.05); c=smax(c,.3-q,.05); c=smax(c,-(z-8.2)-1.1*(y-.35),.05); D.append(c*.85)
    # horns
    px=m-.78; 
    for k in range(9):
        t=k/9; t2=(k+1)/9; f=lambda t:(.72+1.05*np.sin(t*1.75),-.1-.25*t,8.55+1.75*t*t-.1*np.sin(t*3.1)); D.append(cap(m,y,z,f(t),f(t2),.25*(1-t)**.8+.03,.25*(1-t2)**.8+.03))
    # cape
    t=np.clip((7.1-z)/7,0,1); hw=1.45+1.05*t; wave=.13*np.sin(x*4.2+.6*np.sin(z*.9))*t+.05*np.sin(x*9+1)*t
    yc=.78+.75*t*t+.2*np.sin(t*3.1)+wave-.16*(x/hw)**2*3
    c=smax(smax(np.abs(y-yc)-.13,np.abs(x)-hw,.08),np.abs(z-3.68)-3.55,.08)*.7; D.append(c)
    if which: return np.argmin(np.stack(D),0)
    d=D[0]
    for e in D[1:]: d=smin(d,e,.035)
    return d
if __name__=='__main__':
    from scipy.ndimage import gaussian_filter, map_coordinates
    import collections, struct, zlib; METAL=[2,3,5,8,14,15,16,17,20,21]+list(range(22,31))
    s=.04; lo=np.array([-3,-2.7,-.2]); hi=np.array([3,2.4,10.7]); n=((hi-lo)/s).astype(int)
    g=np.meshgrid(*[lo[i]+s*np.arange(n[i]) for i in range(3)],indexing='ij'); v=sdf(*[k.astype(np.float32) for k in g])
    v=np.maximum(v, .03-g[2])   # a flat foot
    v=gaussian_filter(v,.75)
    p,f,_,_=marching_cubes(v,0,spacing=(s,)*3); p+=lo
    m=max(trimesh.Trimesh(p,f).split(),key=lambda q:len(q.faces)); best=None
    for N in range(23000,24500,300):
        for agg in (3,5,7):
            pv,pf=fast_simplification.simplify(m.vertices.astype(np.float32),m.faces.astype(np.int32),target_count=N,agg=agg)
            q=np.round((pv-lo)/(hi-lo)*65535).astype(np.int64); u,inv=np.unique(q,axis=0,return_inverse=True); pf=inv.ravel()[pf]
            pf=pf[(pf[:,0]!=pf[:,1])&(pf[:,1]!=pf[:,2])&(pf[:,0]!=pf[:,2])]
            e=collections.Counter(map(tuple,np.sort(pf[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1)))
            d=collections.Counter()
            for a,b in pf[:,[0,1,1,2,2,0]].reshape(-1,2).tolist(): d[(min(a,b),max(a,b))]+=1 if a<b else -1
            bad=sum(c!=2 for c in e.values())
            if all(c==0 for c in d.values()) and (best is None or bad<best[2]): best=(u,pf,bad)
    print('found',N,agg,best is not None); u,pf,bad=best; print('double edges',bad); pv=u/65535*(hi-lo)+lo
    G=np.stack(np.gradient(v),0); nn=np.stack([map_coordinates(G[k],((pv-lo)/s).T,order=1) for k in range(3)],1); nn/=np.linalg.norm(nn,axis=1,keepdims=True)
    ao=np.ones(len(pv))
    for dist,w in ((.12,.25),(.3,.3),(.65,.35),(1.3,.35)):
        q=map_coordinates(v,((pv+nn*dist-lo)/s).T,order=1,mode='nearest'); ao-=w*np.clip((dist-q)/dist,0,1)
    ao=np.clip(ao,0,1); part=sdf(*pv.T,which=True); print('parts',np.bincount(part)); metal=np.isin(part,METAL)
    k=trimesh.Trimesh(pv,pf,process=False); print(len(pv),len(pf),k.is_watertight,k.volume); k.export('guard.ply')
    # order the triangles by place: it packs better
    o=np.argsort(pf.min(axis=1),kind='stable'); pf=pf[o]
    raw=struct.pack('<4sII6f',b'GUA2',len(pv),len(pf),*lo,*hi)+u.astype('<u2').tobytes()+np.round(nn*127).astype('i1').tobytes()+(np.round(ao*127).astype(np.uint8)*2+metal).astype(np.uint8).tobytes()+pf.astype('<u2').tobytes()
    z=zlib.compress(raw,9); open('guardian.bin','wb').write(z); print(len(raw),len(z))
