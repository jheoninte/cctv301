"""Compare a clip's frames against its keyframe: prints worst shift/scale (frame vs keyframe framing)."""
import cv2,sys,numpy as np
clip,kf=sys.argv[1],sys.argv[2]
orb=cv2.ORB_create(2000); bf=cv2.BFMatcher(cv2.NORM_HAMMING,crossCheck=True)
def feat(g): g=cv2.GaussianBlur(cv2.cvtColor(g,cv2.COLOR_BGR2GRAY),(5,5),0); return orb.detectAndCompute(g,None)
k=cv2.resize(cv2.imread(kf),(1280,720)); K=feat(k)
cap=cv2.VideoCapture(clip); fps=cap.get(cv2.CAP_PROP_FPS) or 24; i=0; worst=(0,0,0); first=None
while True:
    ok,f=cap.read()
    if not ok: break
    if i%int(fps/2)==0:
        f=cv2.resize(f,(1280,720)); F=feat(f)
        m=sorted(bf.match(K[1],F[1]),key=lambda x:x.distance)[:600]
        a=np.float32([K[0][x.queryIdx].pt for x in m]); b=np.float32([F[0][x.trainIdx].pt for x in m])
        M,_=cv2.estimateAffinePartial2D(b,a,ransacReprojThreshold=2)
        if M is not None:
            s=np.hypot(M[0,0],M[1,0]); c=np.array([640,360]); d=np.hypot(*(M[:,:2]@c+M[:,2]-c))
            v=(d,abs(s-1)*100,i/fps)
            if first is None: first=v
            if d+abs(s-1)*640>worst[0]+worst[1]*6.4: worst=v
    i+=1
print(f"{'MOVES' if worst[0]>4 or worst[1]>0.8 else 'ok   '} vsKF first={first[0]:.1f}px/{first[1]:.2f}% worst={worst[0]:.1f}px/{worst[1]:.2f}% t={worst[2]:.1f}s {clip}")
