"""CCTV signal-trouble effects for a clip: stalls (freeze, skip, tearing/snow) and
buffering pixelation. usage:
  python tools/cctv_glitch.py in.mp4 out.mp4 [--stall T:HOLD:NOISE ...] [--blocky P]
         [--pixel T:LEN ...] [--from T] [--seed N]
  --stall 5.2:6:4   freeze 6 frames at 5.2 s, then noise frames over the jump
  --blocky 0.3      chance per frame of light macroblock damage (dot break-up)
  --pixel 3.0:3     whole frame drops to coarse blocks for 3 frames (buffering)
  --from 5.0        --blocky only applies after this time
  --lead 1.4        the first 1.4 s stutter, then freeze under heavy noise and jump to 1.4 s
  --lead-hold 0.5   with --lead: last real frame shown before the freeze (default = lead)
Frames stay at 24 fps; duration is unchanged."""
import sys, subprocess, numpy as np, cv2
a = sys.argv[1:]
src, out = a[0], a[1]
def opts(k):
    return [a[i + 1] for i in range(len(a) - 1) if a[i] == k]
def opt(k, d):
    v = opts(k); return type(d)(v[-1]) if v else d
rng = np.random.default_rng(opt('--seed', 7))
raw = subprocess.run(f"ffmpeg -v error -i {src} -f rawvideo -pix_fmt bgr24 -", shell=True, capture_output=True).stdout
H, W = 720, 1280
F = np.frombuffer(raw, np.uint8).reshape(-1, H, W, 3); N = len(F)
idx = list(range(N)); nz = {}; px = set()
for s in opts('--stall'):
    t, hold, n = s.split(':'); f0 = int(float(t) * 24); hold, n = int(hold), int(n)
    for k in range(hold):
        if f0 + k < N: idx[f0 + k] = f0
    for k in range(n):
        j = f0 + hold - 1 - n // 2 + k
        if 0 <= j < N: nz[j] = k
for s in opts('--pixel'):
    t, ln = s.split(':'); f0 = int(float(t) * 24)
    px.update(range(f0, min(N, f0 + int(ln))))
L = opt('--lead', 0.0); LF = int(L * 24)
HF = opt('--lead-hold', LF / 24) * 24  # last frame shown before the jump (hides what happens in between)
HF = int(min(HF, LF))
for j in range(min(LF, N)):
    if j < HF:
        idx[j] = j - j % 3; nz[j] = 2 if j % 4 else 1   # stuttering, damaged signal
    elif j < LF - 3:
        idx[j] = HF; nz[j] = 0                          # frozen under heavy noise
    else:
        idx[j] = LF; nz[j] = 1 if j < LF - 1 else 2
P = opt('--blocky', 0.0); T0 = opt('--from', 0.0)
def tear(o, strength):
    for _ in range(rng.integers(3, 7)):
        y = rng.integers(0, H - 40); hh = rng.integers(6, 60); dx = int(rng.integers(-120, 120) * strength)
        o[y:y + hh] = np.roll(o[y:y + hh], dx, axis=1)
def blocks(o, count):
    for _ in range(count):
        y = rng.integers(0, H - 48) // 16 * 16; x = rng.integers(0, W - 96) // 16 * 16
        bh, bw = 16 * rng.integers(1, 4), 16 * rng.integers(2, 8)
        sy = int(np.clip(y + rng.integers(-64, 64), 0, H - bh)); sx = int(np.clip(x + rng.integers(-128, 128), 0, W - bw))
        o[y:y + bh, x:x + bw] = o[sy:sy + bh, sx:sx + bw]
def pixelate(o, x, y, w, h, b):
    r = o[y:y + h, x:x + w]
    s = cv2.resize(r, (max(1, w // b), max(1, h // b)), interpolation=cv2.INTER_AREA)
    o[y:y + h, x:x + w] = cv2.resize(s, (w, h), interpolation=cv2.INTER_NEAREST)
def noise(o, strength):
    o = o.astype(np.int16)
    o += rng.normal(0, 38 * strength, (H // 2, W // 2, 1)).repeat(2, 0).repeat(2, 1).astype(np.int16)
    y = rng.integers(0, H - 80); o[y:y + rng.integers(20, 80)] += int(70 * strength)
    return np.clip(o * (1 - 0.25 * strength), 0, 255).astype(np.uint8)
p = subprocess.Popen(f"ffmpeg -v error -y -f rawvideo -pix_fmt bgr24 -s {W}x{H} -r 24 -i - -c:v libx264 -crf 12 -pix_fmt yuv420p {out}", shell=True, stdin=subprocess.PIPE)
for i in range(N):
    f = F[idx[i]].copy()
    if i in px:
        pixelate(f, 0, 0, W, H, int(rng.integers(12, 24)))
        f = noise(f, 0.25)
    if P > 0 and i / 24 >= T0 and rng.random() < P:
        for _ in range(rng.integers(2, 6)):
            w, h = int(rng.integers(6, 20)) * 16, int(rng.integers(3, 10)) * 16
            x, y = int(rng.integers(0, W - w)) // 16 * 16, int(rng.integers(0, H - h)) // 16 * 16
            pixelate(f, x, y, w, h, int(rng.integers(8, 20)))
        blocks(f, int(rng.integers(2, 6)))
    if i in nz:
        st = [1.0, 0.7, 0.45, 0.3][min(nz[i], 3)]
        o = f.astype(np.int16); tear(o, st); o = np.clip(o, 0, 255).astype(np.uint8)
        blocks(o, int(rng.integers(4, 12) * st)); f = noise(o, st)
    p.stdin.write(f.tobytes())
p.stdin.close(); p.wait()
