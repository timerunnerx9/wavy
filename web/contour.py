
import sys, json, glob, os
sys.path.insert(0, '/workspace/intonation-app')
from pitch import read_wav, track
import numpy as np

def median_filter(a, k=5):
    out = a.copy(); h = k//2
    for i in range(len(a)):
        w = a[max(0,i-h):i+h+1]; w = w[~np.isnan(w)]
        out[i] = np.median(w) if len(w) else np.nan
    return out

def clean(f, r):
    f = f.astype(float).copy()
    peak = r.max() if len(r) else 0
    f[(f <= 0) | (r < 0.06*peak)] = np.nan
    for _ in range(3):
        med = median_filter(f, 15)
        for i in range(len(f)):
            if np.isnan(f[i]) or np.isnan(med[i]): continue
            best = f[i]
            for k in (2.0, 0.5, 3.0, 1/3):
                if abs(np.log2(f[i]*k/med[i])) + 0.25 < abs(np.log2(best/med[i])):
                    best = f[i]*k
            f[i] = best
    med = median_filter(f, 5)
    bad = ~np.isnan(f) & ~np.isnan(med) & (np.abs(12*np.log2(f/med)) > 4)
    f[bad] = np.nan
    # drop tiny isolated voiced islands (<4 frames)
    v = ~np.isnan(f); i = 0
    while i < len(f):
        if v[i]:
            j = i
            while j < len(f) and v[j]: j += 1
            if j - i < 4: f[i:j] = np.nan
            i = j
        else: i += 1
    f = median_filter(f, 3)
    return f

def contour(path):
    x, sr = read_wav(path)
    f, r = track(x, sr)
    f = clean(f, r)
    idx = np.where(~np.isnan(f))[0]
    if len(idx) < 5: return None
    a, b = idx[0], idx[-1]
    f = f[a:b+1]
    med = np.nanmedian(f)
    st = 12*np.log2(f/med)
    hop = int(sr*0.01); win = int(sr*0.04)
    env = []
    for i in range(a, b+1):
        seg = x[i*hop:i*hop+win]
        env.append(float(np.max(np.abs(seg))) if len(seg) else 0.0)
    env = np.array(env); env = env/(env.max() or 1)
    return dict(medianHz=round(float(med),1),
                st=[None if np.isnan(v) else round(float(v),2) for v in st],
                env=[round(float(v),3) for v in env])

if __name__ == "__main__":
    sents = json.load(open('/workspace/intonation-app/sentences.json'))
    out = []
    for g in sents["groups"]:
        items = []
        for i, s in enumerate(g["items"]):
            base = f"/workspace/intonation-app/models/{g['id']}_{i}"
            c = contour(base + ".wav")
            items.append(dict(text=s, contour=c, audio=base + ".mp3"))
            v = [x for x in c["st"] if x is not None]
            print(g["id"], i, s, "frames", len(c["st"]), "range", round(max(v)-min(v),1))
        out.append(dict(id=g["id"], name=g["name"], tip=g["tip"], pattern=g["pattern"], items=items))
    json.dump(out, open('/workspace/intonation-app/models.json','w'))
