#!/usr/bin/env python3
"""Detect camera movement in "fixed camera" clips. usage: python tools/camshake.py clip.mp4 [...]  (MOVES = shift > 4 px or scale > 0.8% vs the first frame; needs opencv-python)"""
import cv2, sys, numpy as np
def analyze(path, fps=4):
    cap=cv2.VideoCapture(path); src=cap.get(cv2.CAP_PROP_FPS) or 24; step=max(1,int(round(src/fps)))
    orb=cv2.ORB_create(1500); bf=cv2.BFMatcher(cv2.NORM_HAMMING, crossCheck=True)
    ref=None; i=0; worst=(0,0,0)
    while True:
        ok,f=cap.read()
        if not ok: break
        if i%step==0:
            g=cv2.cvtColor(cv2.resize(f,(640,360)),cv2.COLOR_BGR2GRAY); g=cv2.GaussianBlur(g,(3,3),0)
            k,d=orb.detectAndCompute(g,None)
            if ref is None: ref=(k,d)
            elif d is not None and ref[1] is not None:
                m=bf.match(ref[1],d)
                if len(m)>=20:
                    a=np.float32([ref[0][x.queryIdx].pt for x in m]); b=np.float32([k[x.trainIdx].pt for x in m])
                    M,inl=cv2.estimateAffinePartial2D(a,b,ransacReprojThreshold=2.0)
                    if M is not None:
                        s=np.sqrt(M[0,0]**2+M[1,0]**2); t=np.hypot(M[0,2],M[1,2])*2  # back to 1280 scale
                        if t>worst[0] or abs(s-1)>worst[1]: worst=(max(worst[0],t),max(worst[1],abs(s-1)),i/src)
        i+=1
    return worst
for p in sys.argv[1:]:
    t,s,at=analyze(p)
    flag='MOVES' if t>4 or s>0.008 else 'ok'
    print(f"{flag:5} shift={t:5.1f}px scale={s*100:4.2f}% t={at:4.1f}s {p}")
