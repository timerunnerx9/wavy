
import json, base64, os
d = json.load(open('/workspace/intonation-app/models.json'))
for g in d:
    for it in g["items"]:
        b = base64.b64encode(open(it["audio"], "rb").read()).decode()
        it["audio"] = "data:audio/mpeg;base64," + b
t = open('/workspace/intonation-app/template.html').read()
out = t.replace("/*__MODELS__*/[]", json.dumps(d, separators=(",", ":")))
os.makedirs('/workspace/intonation-app/site', exist_ok=True)
open('/workspace/intonation-app/site/index.html', "w").write(out)
open('/workspace/intonation-app/intonation-practice.html', "w").write(out)
print(len(out))
