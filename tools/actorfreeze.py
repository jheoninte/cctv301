"""Frozen background with a clean plate built from frames away from the actor, plus a whole-body actor box (no head/limb cut-outs). usage: python tools/actorfreeze.py locked.mp4 out.mp4  (writes out.mp4_plate.jpg)"""
import numpy as np,subprocess,cv2,sys
src,out=sys.argv[1],sys.argv[2]
raw=subprocess.run(f"ffmpeg -v error -i {src} -f rawvideo -pix_fmt bgr24 -",shell=True,capture_output=True).stdout
F=np.frombuffer(raw,np.uint8).reshape(-1,720,1280,3); N=len(F)
G=np.stack([cv2.cvtColor(f,cv2.COLOR_BGR2GRAY) for f in F]).astype(np.int16)
med=np.median(G[::2],0)
boxes=[]
for g in G:
    m=(cv2.GaussianBlur(np.abs(g-med).astype(np.uint8),(9,9),0)>28).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((13,13),np.uint8))
    n,lab,st,_=cv2.connectedComponentsWithStats(m)
    if n>1:
        i=1+int(np.argmax(st[1:,4])); x,y,w,h,a=st[i]
        if a<1500: boxes.append(None); continue
        X0,Y0,X1,Y1=x,y,x+w,y+h; cx=x+w/2
        for jj in range(1,n):
            xx,yy,ww,hh,aa=st[jj]
            if jj!=i and aa>300 and abs(xx+ww/2-cx)<1.2*w+40 and yy<Y1+0.8*h and yy+hh>Y0-0.5*h:
                X0,Y0,X1,Y1=min(X0,xx),min(Y0,yy),max(X1,xx+ww),max(Y1,yy+hh)
        boxes.append((X0,Y0,X1-X0,Y1-Y0))
    else: boxes.append(None)
# smooth boxes over time (union of neighbours) 
valid=np.ones((N,720,1280),bool)
for j in range(N):
    for jj in range(max(0,j-3),min(N,j+4)):
        b=boxes[jj]
        if b: x,y,w,h=b; valid[j,max(0,y-90):y+h+60,max(0,x-80):x+w+80]=False
cnt=valid.sum(0)
plate=np.zeros((720,1280,3),np.float32)
for c in range(3):
    arr=np.where(valid,F[...,c],np.nan).astype(np.float32)
    plate[...,c]=np.nanmedian(arr,0)
bad=cnt==0; print('uncovered px',int(bad.sum()))
if bad.any():
    fb=np.median(F[::2],0); plate[bad]=fb[bad]
cv2.imwrite(out+'_plate.jpg',plate.astype(np.uint8))
pg=cv2.cvtColor(plate.astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.int16)
rng=np.random.default_rng(0)
p=subprocess.Popen(f"ffmpeg -v error -y -f rawvideo -pix_fmt bgr24 -s 1280x720 -r 24 -i - -c:v libx264 -crf 12 -pix_fmt yuv420p {out}",shell=True,stdin=subprocess.PIPE)
for j,f in enumerate(F):
    k=np.zeros((720,1280),np.uint8)
    b=boxes[j]
    if b:
        x,y,w,h=b; y0,y1,x0,x1=max(0,y-50),y+h+40,max(0,x-40),x+w+40
        d=cv2.GaussianBlur(np.abs(G[j]-pg).astype(np.uint8),(5,5),0)
        m=(d>14).astype(np.uint8); box=np.zeros_like(m); box[y0:y1,x0:x1]=1; m*=box
        m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((25,25),np.uint8))
        n,lab,st,_=cv2.connectedComponentsWithStats(m)
        pts=[]
        for i in range(1,n):
            if st[i,4]>800: pts.append(np.column_stack(np.where(lab==i))[:,::-1])
        if pts:
            P=np.concatenate(pts); hull=cv2.convexHull(P.astype(np.int32)); cv2.fillPoly(k,[hull],1)
    if b:
        x,y,w,h=b; cv2.rectangle(k,(max(0,x-25),max(0,int(y-0.3*h)-25)),(x+w+25,y+h+25),1,-1)
    k=cv2.dilate(k,np.ones((15,15),np.uint8))
    a=cv2.GaussianBlur(k.astype(np.float32),(0,0),6)[...,None]
    noise=cv2.resize(rng.normal(0,2.0,(360,640)).astype(np.float32),(1280,720))[...,None]
    o=(f*a+np.clip(plate+noise,0,255)*(1-a)).astype(np.uint8)
    p.stdin.write(o.tobytes())
p.stdin.close(); p.wait()
