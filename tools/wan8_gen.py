"""Generate a clip with Wan 2.2 14B image-to-video on 8scale (first frame = a camera plate).
usage: wan8_gen.py first_frame.jpg "prompt" out.mp4 [--seconds 5] [--res 480p]
Needs the env var EIGHTSCALE_API_KEY. The job runs async: POST 8scale.run/wan-2.2/14b/image-to-video,
poll 8scale.run/status/<id>, download the result (served from m.8scale.com).
Output is 832x480 at 16 fps for 480p; then: ffmpeg scale=1280:720,fps=24 -> lockh.py -> bgfreeze.py."""
import base64, json, os, sys, time, urllib.request

a = sys.argv[1:]
img, prompt, out = a[:3]
opt = lambda k, d: type(d)(a[a.index(k) + 1]) if k in a else d
secs, res = opt('--seconds', 5), opt('--res', '480p')
H = {"Authorization": "Bearer " + os.environ["EIGHTSCALE_API_KEY"], "Content-Type": "application/json"}
mime = 'image/png' if img.lower().endswith('.png') else 'image/jpeg'
body = {"prompt": prompt, "image": f"data:{mime};base64," + base64.b64encode(open(img, 'rb').read()).decode(),
        "resolution": res, "aspect_ratio": "16:9", "seconds": secs}
req = urllib.request.Request("https://8scale.run/wan-2.2/14b/image-to-video", data=json.dumps(body).encode(), headers=H)
rid = json.loads(urllib.request.urlopen(req, timeout=120).read())["requestId"]
print('request', rid, flush=True)
while True:
    time.sleep(3)
    j = json.loads(urllib.request.urlopen(urllib.request.Request("https://8scale.run/status/" + rid, headers=H), timeout=60).read())
    if j.get('status') in ('COMPLETED', 'FAILED', 'CANCELLED'):
        break
if j['status'] != 'COMPLETED':
    sys.exit(f"job {rid} {j['status']}: {j}")
urllib.request.urlretrieve(j['output'], out)
print('saved', out, f"{j.get('executionTimeMs', 0) / 1000:.1f}s")
