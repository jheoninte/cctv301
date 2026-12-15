"""Lock a fixed-camera clip whose framing is off by a CONSTANT amount (shifted/zoomed vs the camera plate).
usage: lockconst.py in.ogv out.ogv plate.jpg [--full]
Estimates ONE similarity transform (shift+scale+rotation) from features near the frame border
(actors usually stand in the middle) over many frames, takes the median, warps every frame with it.
Uncovered borders are filled from the plate (colour-matched). Safer than lockh.py when people
fill the frame (elevators, close-ups), because the transform cannot jitter."""
import cv2, sys, subprocess, numpy as np
src,dst,pp=sys.argv[1:4]; full='--full' in sys.argv
cap=cv2.VideoCapture(src); fps=cap.get(cv2.CAP_PROP_FPS) or 24; F=[]
while True:
    ok,f=cap.read()
    if not ok: break
    F.append(cv2.resize(f,(1280,720)))
W,H=1280,720; P=cv2.resize(cv2.imread(pp),(W,H))
mask=np.full((H,W),255,np.uint8)
if not full: mask[int(H*.22):int(H*.95),int(W*.25):int(W*.75)]=0
sift=cv2.SIFT_create(4000); bf=cv2.BFMatcher()
g=lambda im: cv2.equalizeHist(cv2.cvtColor(im,cv2.COLOR_BGR2GRAY))
kp,dp=sift.detectAndCompute(g(P),mask)
params=[]
for f in F[::max(1,len(F)//24)]:
    k,d=sift.detectAndCompute(g(f),mask)
    if d is None: continue
    ms=[m for m,n in (x for x in bf.knnMatch(d,dp,k=2) if len(x)==2) if m.distance<0.75*n.distance]
    if len(ms)<15: continue
    a=np.float32([k[m.queryIdx].pt for m in ms]); b=np.float32([kp[m.trainIdx].pt for m in ms])
    M,inl=cv2.estimateAffinePartial2D(a,b,ransacReprojThreshold=3.0)
    if M is not None and inl.sum()>=12:
        s=np.hypot(M[0,0],M[1,0]); r=np.arctan2(M[1,0],M[0,0]); params.append((s,r,M[0,2],M[1,2],int(inl.sum())))
A=np.array(params); s,r,tx,ty=np.median(A[:,:4],axis=0)
print(f"samples={len(A)} scale={s:.4f} rot={np.degrees(r):.2f}deg shift=({tx:.1f},{ty:.1f}) spread_t={A[:,2:4].std(0).max():.1f}px inl_med={int(np.median(A[:,4]))}")
M=np.float32([[s*np.cos(r),-s*np.sin(r),tx],[s*np.sin(r),s*np.cos(r),ty]])
ones=np.full((H,W),255,np.uint8); cov=cv2.erode(cv2.warpAffine(ones,M,(W,H),flags=cv2.INTER_NEAREST),np.ones((9,9),np.uint8))
mm=cv2.GaussianBlur(cov,(31,31),0).astype(np.float32)[...,None]/255; hv=cov>0
vc=['-c:v','libtheora','-q:v','7','-c:a','libvorbis','-q:a','3'] if dst.endswith('.ogv') else ['-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-c:a','aac']
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(fps),'-i','-','-i',src,'-map','0:v','-map','1:a?']+vc+[dst],stdin=subprocess.PIPE)
Pf=P.astype(np.float32)
for f in F:
    w=cv2.warpAffine(f,M,(W,H)).astype(np.float32); kb=Pf.copy()
    for c in range(3):
        a=w[...,c][hv]; b=Pf[...,c][hv]; kb[...,c]=(Pf[...,c]-b.mean())/(b.std()+1e-3)*a.std()+a.mean()
    p.stdin.write(np.clip(w*mm+kb*(1-mm),0,255).astype(np.uint8).tobytes())
p.stdin.close(); p.wait(); print("fill",f"{1-hv.mean():.3f}")
