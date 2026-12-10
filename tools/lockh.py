"""Lock a clip to its camera keyframe with a per-frame homography (handles Veo pans/zooms).
usage: lockh.py in.mp4 out.mp4 keyframe.jpg
Areas the clip never saw are filled from the keyframe (colour-matched)."""
import cv2, sys, subprocess, numpy as np
src,dst,kfp=sys.argv[1:4]
cap=cv2.VideoCapture(src); fps=cap.get(cv2.CAP_PROP_FPS) or 24; frames=[]
while True:
    ok,f=cap.read()
    if not ok: break
    frames.append(cv2.resize(f,(1280,720)))
W,H=1280,720
KF=cv2.resize(cv2.imread(kfp),(W,H))
sift=cv2.SIFT_create(4000); 
def feat(f): return sift.detectAndCompute(cv2.cvtColor(f,cv2.COLOR_BGR2GRAY),None)
kk,kd=feat(KF); fl=cv2.FlannBasedMatcher(dict(algorithm=1,trees=5),dict(checks=64))
Hs=[]; inl=[]
for f in frames:
    fk,fd=feat(f); Hm=None; n=0
    if fd is not None and len(fk)>20:
        ms=fl.knnMatch(fd,kd,k=2); good=[m for m,n2 in (x for x in ms if len(x)==2) if m.distance<0.7*n2.distance]
        if len(good)>=20:
            a=np.float32([fk[m.queryIdx].pt for m in good]); b=np.float32([kk[m.trainIdx].pt for m in good])
            Hm,mask=cv2.findHomography(a,b,cv2.RANSAC,3.0); n=int(mask.sum()) if mask is not None else 0
    Hs.append(Hm if Hm is not None else (Hs[-1] if Hs else np.eye(3))); inl.append(n)
# smooth by averaging the projected corner positions over 7 frames
C=np.float32([[0,0],[W,0],[W,H],[0,H]]).reshape(-1,1,2)
P=np.array([cv2.perspectiveTransform(C,h/h[2,2]).reshape(-1) for h in Hs])
k=7; pad=np.pad(P,((k//2,k//2),(0,0)),mode='edge'); S=np.array([pad[i:i+k].mean(0) for i in range(len(P))])
disp=np.abs(S-C.reshape(-1)).reshape(len(S),4,2); 
print(f"inliers min={min(inl)} median={int(np.median(inl))} corner_disp max={disp.max():.0f}px med={np.median(disp.max(axis=(1,2))):.0f}px")
vc=['-c:v','libtheora','-q:v','7','-c:a','libvorbis','-q:a','3'] if dst.endswith('.ogv') else ['-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-c:a','aac']
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(fps),'-i','-','-i',src,'-map','0:v','-map','1:a?']+vc+[dst],stdin=subprocess.PIPE)
fills=[]; ones=np.full((H,W),255,np.uint8); kff=KF.astype(np.float32)
# warp every frame first, so uncovered borders can be filled from the nearest frame (in time) that saw them
WF=[]; WM=[]
for f,s in zip(frames,S):
    Hm=cv2.getPerspectiveTransform(C.reshape(-1,2),s.reshape(-1,2).astype(np.float32))
    WF.append(cv2.warpPerspective(f,Hm,(W,H))); WM.append(cv2.erode(cv2.warpPerspective(ones,Hm,(W,H),flags=cv2.INTER_NEAREST),np.ones((9,9),np.uint8)))
n=len(WF)
for i in range(n):
    w=WF[i].astype(np.float32); m=WM[i]; fills.append(1-(m>0).mean())
    base=w.copy(); have=(m>0)
    for d in range(1,n):
        if have.all(): break
        for j in (i-d,i+d):
            if 0<=j<n:
                add=(WM[j]>0)&~have
                if add.any(): base[add]=WF[j][add]; have|=add
    if not have.all():
        mb=m>0; kb=kff.copy()
        if mb.sum()>1000:
            for c in range(3):
                a=w[...,c][mb]; b=kff[...,c][mb]; kb[...,c]=(kff[...,c]-b.mean())/(b.std()+1e-3)*a.std()+a.mean()
        base[~have]=np.clip(kb,0,255)[~have]
    mm=cv2.GaussianBlur(m,(21,21),0).astype(np.float32)[...,None]/255
    out=w*mm+base*(1-mm)
    p.stdin.write(out.astype(np.uint8).tobytes())
p.stdin.close(); p.wait()
print(f"fill max={max(fills):.2f}")
