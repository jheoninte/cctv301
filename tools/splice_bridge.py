"""splice.py orig.ogv out.ogv start_s end_s bridge.mp4 : replace [start,end) frames of orig with bridge, 3-frame crossfades; keep orig audio"""
import cv2, sys, subprocess, numpy as np
src, dst, a, b, br = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
def read(p):
    raw = subprocess.run(['ffmpeg','-v','error','-i',p,'-f','rawvideo','-pix_fmt','bgr24','-r','24','-'], capture_output=True).stdout
    a = np.frombuffer(raw, np.uint8).reshape(-1, 720, 1280, 3)
    return [f.copy() for f in a]
O = read(src); B = read(br); ia, ib = round(a*24), round(b*24)
if len(B) != ib-ia:  # resample bridge to exact length
    idx = np.linspace(0, len(B)-1, ib-ia).round().astype(int); B = [B[i] for i in idx]
out = O[:ia] + B + O[ib:]
for s in (ia, ib):  # crossfade 3 frames around each seam: blend bridge with orig continuation
    for k in range(-1, 2):
        i = s+k
        if 0 <= i < len(out):
            w = (k+2)/4.0
            o_i = O[i] if i < len(O) else out[i]
            b_i = B[min(max(i-ia, 0), len(B)-1)]
            x, y = (o_i, b_i) if s == ia else (b_i, o_i)
            out[i] = cv2.addWeighted(x, 1-w, y, w, 0)
H, W = out[0].shape[:2]
p = subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','24','-i','-','-i',src,'-map','0:v','-map','1:a?','-c:v','libtheora','-q:v','7','-c:a','libvorbis','-q:a','3','-shortest',dst], stdin=subprocess.PIPE)
for f in out: p.stdin.write(f.tobytes())
p.stdin.close(); p.wait(); print("ok", dst, len(O), "->", len(out), "frames")
