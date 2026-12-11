"""EXPERIMENTAL (2026-12-11, artifacts around moving people; not used for any shipped clip).
Move the action of a fixed-camera corridor clip deeper (or nearer) along the corridor.
usage: relocate.py clip.mp4 plate.jpg out.mp4 vpx vpy y_from y_to y_end [thr]
  plate   the empty camera keyframe the clip was made from
  vp      vanishing point of the corridor (image px, 1280x720)
  y_from  floor y where the action happens in the clip (e.g. bottom of door 302)
  y_to    floor y where it should happen (e.g. bottom of door 303)
  y_end   floor y of the far end (kept in place)
The background is the plate, colour-matched to the clip. Moving pixels (people, boxes)
are cut out by difference to it and rescaled about the vanishing point, with a depth
remap that sends y_from to y_to and leaves the far end where it is."""
import cv2, sys, subprocess, numpy as np
src, platep, dst = sys.argv[1:4]
vx, vy, yf, yt, ye = map(float, sys.argv[4:9]); thr = float(sys.argv[9]) if len(sys.argv) > 9 else 40
cap = cv2.VideoCapture(src); fps = cap.get(cv2.CAP_PROP_FPS) or 24; F = []
while True:
    ok, f = cap.read()
    if not ok: break
    F.append(cv2.resize(f, (1280, 720)))
pl = cv2.resize(cv2.imread(platep), (1280, 720)).astype(np.float32)
f0 = np.median(np.stack(F[:3]), axis=0).astype(np.float32)
bg = np.stack([(pl[..., c] - pl[..., c].mean()) / (pl[..., c].std() + 1e-3) * f0[..., c].std() + f0[..., c].mean() for c in range(3)], 2)
bg = np.clip(bg, 0, 255).astype(np.uint8)
Z = lambda y: 1.0 / max(y - vy, 1.0)
z1, z2, ze = Z(yf), Z(yt), Z(ye); b = (ze - z2) / (ze - z1); a = ze - b * ze
def scale_for(yfoot):
    z = Z(yfoot); return z / (a + b * z)  # image size ratio new/old
H, W = 720, 1280
import os; DBG = os.environ.get("DBG")
p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', str(fps), '-i', '-', '-i', src,
                      '-map', '0:v', '-map', '1:a?', '-c:v', 'libx264', '-crf', '16', '-pix_fmt', 'yuv420p', '-c:a', 'aac', dst], stdin=subprocess.PIPE)
bgf = bg.astype(np.float32); prev = None
for f in F:
    g = bgf.mean((0, 1)) / (f.astype(np.float32).mean((0, 1)) + 1e-3)
    d = cv2.GaussianBlur(np.abs(cv2.GaussianBlur(f, (5, 5), 0).astype(np.float32) * g - cv2.GaussianBlur(bg, (5, 5), 0)).max(2), (9, 9), 0)
    m = (d > thr).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for i in range(1, n):
        if st[i, cv2.CC_STAT_AREA] > 400: keep[lab == i] = 255
    out = bgf.copy()
    if keep.any():
        ys = np.where(keep.any(1))[0]; yfoot = ys.max()
        s = scale_for(yfoot); s = s if prev is None else 0.7 * prev + 0.3 * s; prev = s
        if DBG: print(len(F), yfoot, round(s, 3), int(keep.sum() / 255))
        M = np.float32([[s, 0, vx * (1 - s)], [0, s, vy * (1 - s)]])
        km = cv2.GaussianBlur(cv2.dilate(keep, np.ones((5, 5), np.uint8)), (9, 9), 0)
        wf = cv2.warpAffine(f, M, (W, H)).astype(np.float32)
        wm = cv2.warpAffine(km, M, (W, H)).astype(np.float32)[..., None] / 255
        out = wf * wm + bgf * (1 - wm)
    p.stdin.write(np.clip(out, 0, 255).astype(np.uint8).tobytes())
p.stdin.close(); p.wait()
