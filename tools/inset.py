"""EXPERIMENTAL (2026-12-11, artifacts around moving people; not used for any shipped clip).
Composite a clip generated from a cropped keyframe back into the full keyframe.
usage: inset.py clip.mp4 plate.jpg x y w h out.mp4
The clip (any size, made from the plate cropped to x,y,w,h) is resized into that
rectangle; outside it the plate stays still. Each frame is colour-matched to the
plate on a ring just inside the rectangle and blended in with a soft edge."""
import cv2, sys, subprocess, numpy as np
src, platep = sys.argv[1], sys.argv[2]; x, y, w, h = map(int, sys.argv[3:7]); dst = sys.argv[7]
plate = cv2.resize(cv2.imread(platep), (1280, 720)).astype(np.float32)
H, W = plate.shape[:2]
cap = cv2.VideoCapture(src); fps = cap.get(cv2.CAP_PROP_FPS) or 24
f = 24  # feather width in px
m = np.zeros((h, w), np.float32); m[f:-f, f:-f] = 1
m = cv2.GaussianBlur(m, (0, 0), f / 2.5)
# right/bottom edges that touch the frame border need no feather
if x + w >= W: m[:, -f:] = m[:, -f - 1:-f]
if y + h >= H: m[-f:, :] = m[-f - 1:-f, :]
ring = (cv2.GaussianBlur((m > 0.02).astype(np.float32), (0, 0), 1) > 0) & (m < 0.9)
pr = plate[y:y + h, x:x + w]
p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', str(fps), '-i', '-', '-i', src,
                      '-map', '0:v', '-map', '1:a?', '-c:v', 'libx264', '-crf', '16', '-pix_fmt', 'yuv420p', '-c:a', 'aac', dst], stdin=subprocess.PIPE)
while True:
    ok, fr = cap.read()
    if not ok: break
    c = cv2.resize(fr, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)
    for k in range(3):
        a = c[..., k][ring]; b = pr[..., k][ring]
        c[..., k] = (c[..., k] - a.mean()) / (a.std() + 1e-3) * b.std() + b.mean()
    out = plate.copy()
    out[y:y + h, x:x + w] = c * m[..., None] + pr * (1 - m[..., None])
    p.stdin.write(np.clip(out, 0, 255).astype(np.uint8).tobytes())
p.stdin.close(); p.wait()
