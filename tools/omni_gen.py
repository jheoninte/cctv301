"""Omni Flash via REST. submit NAME first last dur prompt_file | poll"""
import sys, time, json, os, urllib.request
from google import genai
from google.genai import types
KEY = os.environ["GEMINI_API_KEY"]; B = "https://generativelanguage.googleapis.com/v1beta"
J = "/tmp/regen/jobs.json"; jobs = json.load(open(J)) if os.path.exists(J) else {}
def req(method, url, body=None, t=100):
    r = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body else None,
        headers={"x-goog-api-key": KEY, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(r, timeout=t) as f: return f.status, f.read()
    except urllib.error.HTTPError as e: return e.code, e.read()
if sys.argv[1] == "submit":
    name, first, last, dur, pf = sys.argv[2:7]
    c = genai.Client(http_options=types.HttpOptions(timeout=60_000, api_version="v1beta"))
    ups = [c.files.upload(file=p) for p in (first, last) if p != "-"]
    body = {"model": os.environ.get("OMNI_MODEL", "gemini-omni-1.2-flash"), "background": True,
        "input": [{"type": "image", "uri": u.uri, "mime_type": u.mime_type} for u in ups] + [{"type": "text", "text": open(pf).read()}],
        "response_format": {"type": "video", "delivery": "uri", "aspect_ratio": "16:9", "duration": f"{dur}s", "resolution": "720p"}}
    t = time.time(); st, raw = req("POST", B + "/interactions", body)
    d = json.loads(raw); print(st, round(time.time()-t, 1), json.dumps({k: d.get(k) for k in ("id", "status", "error")})[:800])
    if d.get("id"): jobs[name] = {"id": d["id"], "t": time.time()}; json.dump(jobs, open(J, "w"), indent=1)
else:
    for name, j in jobs.items():
        if j.get("done"): continue
        st, raw = req("GET", f"{B}/interactions/{j['id']}"); d = json.loads(raw); s = d.get("status", "?")
        if s == "completed":
            uri = None
            for o in d.get("outputs", []) + [x for st_ in d.get("steps", []) for x in (st_.get("content") or [])]:
                if isinstance(o, dict) and o.get("type") == "video": uri = o.get("uri")
            if not uri:
                txt = json.dumps(d); i = txt.find('"uri"'); print(name, "completed, no uri found", txt[:1500]); j["done"] = "nouri"; continue
            r = urllib.request.Request(uri if uri.startswith("http") else f"{B}/{uri}", headers={"x-goog-api-key": KEY})
            with urllib.request.urlopen(r, timeout=300) as f: open(f"/tmp/regen/{name}.mp4", "wb").write(f.read())
            j["done"] = "ok"
        elif s in ("failed", "cancelled"): j["done"] = s; print(json.dumps(d)[:800])
        print(name, s, j.get("done", ""), f"{time.time()-j['t']:.0f}s")
    json.dump(jobs, open(J, "w"), indent=1)
