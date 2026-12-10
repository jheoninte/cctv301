"""Lock a drifting 'fixed camera' clip to its first frame.
usage: lockcam.py in out [--max-zoom 1.10]   (out .ogv => theora/vorbis, .mp4 => h264/aac)"""
import cv2, sys, subprocess, numpy as np
src,dst=sys.argv[1],sys.argv[2]; maxz=float(sys.argv[4]) if len(sys.argv)>4 else 1.10
cap=cv2.VideoCapture(src); fps=cap.get(cv2.CAP_PROP_FPS) or 24
frames=[]
while True:
    ok,f=cap.read()
    if not ok: break
    frames.append(f)
H,W=frames[0].shape[:2]
orb=cv2.ORB_create(3000); bf=cv2.BFMatcher(cv2.NORM_HAMMING,crossCheck=True)
def feat(f):
    g=cv2.cvtColor(f,cv2.COLOR_BGR2GRAY); g=cv2.GaussianBlur(g,(5,5),0); return orb.detectAndCompute(g,None)
# each frame estimated directly against frame 0 (falls back to the previous estimate)
KF=cv2.resize(cv2.imread(sys.argv[5]),(W,H)) if len(sys.argv)>5 else None
ref=feat(KF if KF is not None else frames[0]); Ms=[] if KF is not None else [np.eye(3)]
for f in (frames if KF is not None else frames[1:]):
    cur=feat(f); M=None
    if cur[1] is not None:
        m=sorted(bf.match(ref[1],cur[1]),key=lambda x:x.distance)[:800]
        if len(m)>=15:
            a=np.float32([ref[0][x.queryIdx].pt for x in m]); b=np.float32([cur[0][x.trainIdx].pt for x in m])
            M,_=cv2.estimateAffinePartial2D(b,a,ransacReprojThreshold=1.5,maxIters=5000,confidence=0.999)
    if M is None: Ms.append(Ms[-1] if Ms else np.eye(3)); continue
    A=np.eye(3); A[:2]=M; Ms.append(A)
# smooth (moving average over 9 frames) to remove estimate jitter
P=np.array([[m[0,2],m[1,2],np.arctan2(m[1,0],m[0,0]),np.hypot(m[0,0],m[1,0])] for m in Ms])
k=9; pad=np.pad(P,((k//2,k//2),(0,0)),mode='edge'); S=np.array([pad[i:i+k].mean(0) for i in range(len(P))])
def mat(p):
    c,s=np.cos(p[2])*p[3],np.sin(p[2])*p[3]; return np.array([[c,-s,p[0]],[s,c,p[1]],[0,0,1]])
# zoom needed so warped frames cover the whole canvas
corners=np.array([[0,0,1],[W,0,1],[W,H,1],[0,H,1]]).T; need=1.0
for p in S:
    M=mat(p); 
    # inverse map: canvas pixel -> source pixel must stay inside source; check canvas corners scaled about center
    Mi=np.linalg.inv(M)
    for z in np.arange(1.0,1.5,0.005):
        Z=np.array([[1/z,0,W/2*(1-1/z)],[0,1/z,H/2*(1-1/z)],[0,0,1]])
        q=Mi@Z@corners; q=q[:2]/q[2]
        if (q[0]>=-1).all() and (q[0]<=W+1).all() and (q[1]>=-1).all() and (q[1]<=H+1).all(): need=max(need,z); break
    else: need=9
print(f"zoom_needed={need:.3f}")
if need>maxz: print("TOO_MUCH"); sys.exit(2)
need=1.0
Zf=np.array([[need,0,W/2*(1-need)],[0,need,H/2*(1-need)],[0,0,1]])
vcodec=['-c:v','libtheora','-q:v','7','-c:a','libvorbis','-q:a','3'] if dst.endswith('.ogv') else ['-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-c:a','aac']
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(fps),'-i','-','-i',src,'-map','0:v','-map','1:a?']+vcodec+[dst],stdin=subprocess.PIPE)
base=frames[0].astype(np.float32); ones=np.full((H,W),255,np.uint8)
if KF is not None:
    kw=KF.astype(np.float32)
    for c in range(3):
        kw[...,c]=(kw[...,c]-kw[...,c].mean())/(kw[...,c].std()+1e-3)*base[...,c].std()+base[...,c].mean()
    base=np.clip(kw,0,255); ones=np.full((H,W),255,np.uint8)
for f,pp in zip(frames,S):
    T=mat(pp)[:2]
    w=cv2.warpAffine(f,T,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT)
    m=cv2.warpAffine(ones,T,(W,H),flags=cv2.INTER_NEAREST,borderMode=cv2.BORDER_CONSTANT)
    m=cv2.GaussianBlur(cv2.erode(m,np.ones((5,5),np.uint8)),(15,15),0).astype(np.float32)[...,None]/255
    out=w.astype(np.float32)*m+base*(1-m)
    p.stdin.write(out.astype(np.uint8).tobytes())
p.stdin.close(); p.wait()
