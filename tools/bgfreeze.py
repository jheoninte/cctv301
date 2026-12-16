"""Freeze the background of a fixed-camera clip completely.
usage: bgfreeze.py in_video out.mp4 plate.jpg [--thr 26] [--grow 18] [--debug mask.mp4]
                   [--keep N] [--hull] [--overlay obj.png --ovl-from SEC]  (RGBA still object added to the frozen
                   background from SEC on, e.g. a box that was put down; actors stay in front)

The clip must already be aligned to the plate (lockh.py / lockconst.py). Every pixel that does not
differ from the plate (walls, doors, pipes) is taken from the still plate, so the camera cannot move
by even one pixel. Only the moving parts (people, a box, a door that opens) are cut out of the clip
with a soft mask and laid on top. The plate is colour-matched to the clip (per-channel gain/offset on
background pixels), and fresh sensor grain is added to the frozen background so it does not look
like a photo. Audio is not touched: mux it afterwards."""
import cv2, sys, subprocess, numpy as np

a = sys.argv[1:]
src, dst, pp = a[:3]
opt = lambda k, d: type(d)(a[a.index(k) + 1]) if k in a else d
THR, GROW = opt('--thr', 26), opt('--grow', 18)
dbg = opt('--debug', '')
HULL = '--hull' in a  # fill each kept blob's convex hull (pale clothes on pale walls)
KEEP = opt('--keep', 0)  # keep only the N largest moving blobs (0 = all)
ovl, ovl_from = opt('--overlay', ''), opt('--ovl-from', 0.0)

cap = cv2.VideoCapture(src)
F = []
while True:
    ok, f = cap.read()
    if not ok:
        break
    F.append(cv2.resize(f, (1280, 720)))
if not F:
    sys.exit('no frames (decode .ogv to mp4 with ffmpeg -r 24 first)')
H, W = 720, 1280
P = cv2.resize(cv2.imread(pp), (W, H)).astype(np.float32)

# colour match plate -> clip using pixels that look like background in most frames
S = np.stack(F[::max(1, len(F) // 16)]).astype(np.float32)
med = np.median(S, axis=0)
bgm = (np.abs(cv2.GaussianBlur(med, (9, 9), 0) - cv2.GaussianBlur(P, (9, 9), 0)).max(axis=2) < 40)
Pm = np.empty_like(P)
for c in range(3):
    x, y = P[..., c][bgm], med[..., c][bgm]
    g, o = np.polyfit(x, y, 1)
    Pm[..., c] = P[..., c] * g + o
Pm = np.clip(Pm, 0, 255)
# grain level of the clip in background areas (temporal noise)
noise = float(np.median(np.abs(S[1] - S[0])[np.dstack([bgm] * 3)])) * 0.9 if len(S) > 1 else 3.0
noise = min(max(noise, 1.5), 6.0)


def raw_masks(Pb):
    return [(np.abs(cv2.GaussianBlur(f.astype(np.float32), (7, 7), 0) - Pb).max(axis=2) > THR) for f in F]

# Areas that differ from the plate in most frames are not actors but a small mismatch between the
# plate and this clip (a lamp, a railing edge). Freeze those with the clip's own temporal median.
Pb = cv2.GaussianBlur(Pm, (7, 7), 0)
freq = np.mean(raw_masks(Pb), axis=0)
static = cv2.dilate((freq > 0.6).astype(np.uint8), np.ones((15, 15), np.uint8))
medall = np.median(np.stack(F[::2]).astype(np.float32), axis=0)
sa = cv2.GaussianBlur(static.astype(np.float32), (0, 0), 6)[..., None]
Pm = Pm * (1 - sa) + medall * sa
Pb = cv2.GaussianBlur(Pm, (7, 7), 0)
k_open = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))
k_close = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31))
k_grow = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * GROW + 1, 2 * GROW + 1))
masks = []
for f in F:
    d = np.abs(cv2.GaussianBlur(f.astype(np.float32), (7, 7), 0) - Pb).max(axis=2)
    m = (d > THR).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, k_open)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    ids = [i for i in range(1, n) if st[i, cv2.CC_STAT_AREA] >= 400]
    if KEEP:
        ids = sorted(ids, key=lambda i: -st[i, cv2.CC_STAT_AREA])[:KEEP]
    for i in ids:
        keep[lab == i] = 1
        if HULL:
            ys, xs = np.nonzero(lab == i)
            hull = cv2.convexHull(np.stack([xs, ys], 1).astype(np.int32))
            cv2.fillConvexPoly(keep, hull, 1)
    keep = cv2.morphologyEx(keep, cv2.MORPH_CLOSE, k_close)
    keep = cv2.dilate(keep, k_grow)
    masks.append(keep.astype(np.float32))
# temporal smoothing (+-2 frames, max then mean) so edges do not flicker
out_frames = []
rng = np.random.default_rng(7)
vw = None
if dbg:
    vw = cv2.VideoWriter(dbg, cv2.VideoWriter_fourcc(*'mp4v'), 24, (W // 2, H // 2))
proc = subprocess.Popen(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24',
                         '-s', f'{W}x{H}', '-r', '24', '-i', '-', '-c:v', 'libx264', '-crf', '14',
                         '-pix_fmt', 'yuv420p', dst], stdin=subprocess.PIPE)
for i, f in enumerate(F):
    win = masks[max(0, i - 2):i + 3]
    m = np.maximum.reduce(win) * 0.6 + np.mean(win, axis=0) * 0.4
    al = cv2.GaussianBlur(m, (0, 0), GROW * 0.6)[..., None]
    grain = rng.normal(0, noise, (H // 2, W // 2, 1)).astype(np.float32)
    grain = cv2.resize(grain, (W, H), interpolation=cv2.INTER_LINEAR)[..., None]
    bg = Pm + grain
    if ovl:
        if i == 0:
            O = cv2.imread(ovl, cv2.IMREAD_UNCHANGED).astype(np.float32)
            Oa = O[..., 3:4] / 255.0
        fa = np.clip((i / 24.0 - ovl_from) * 12.0, 0, 1)
        bg = bg * (1 - Oa * fa) + O[..., :3] * Oa * fa
    o = f.astype(np.float32) * al + bg * (1 - al)
    proc.stdin.write(np.clip(o, 0, 255).astype(np.uint8).tobytes())
    if vw is not None:
        vw.write(cv2.resize(cv2.cvtColor((al[..., 0] * 255).astype(np.uint8), cv2.COLOR_GRAY2BGR), (W // 2, H // 2)))
proc.stdin.close()
proc.wait()
if vw is not None:
    vw.release()
cov = float(np.mean([m.mean() for m in masks]))
print(f'static={static.mean():.3f} frames={len(F)} noise={noise:.1f} mean_mask={cov:.3f} max_mask={max(m.mean() for m in masks):.3f}')
