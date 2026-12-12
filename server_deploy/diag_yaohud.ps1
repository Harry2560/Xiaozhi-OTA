<#
  Diagnose yaohud API on public server. ASCII-only.
#>
$ErrorActionPreference = "Stop"
$py = "C:\Program Files\Python311\python.exe"
$ps = Join-Path $env:TEMP "diag_yaohud.py"
@'
# -*- coding: utf-8 -*-
import requests, json
key = "RN65UGarATKMhSCPp2g"
msgs = ["\u6674\u5929", "\u7a3b\u9999", "\u9752\u82b1\u74f7"]
res = []
for msg in msgs:
    try:
        r = requests.get("https://api.yaohud.cn/api/music/kuwo",
                         params={"key": key, "msg": msg, "g": 5}, timeout=20)
        d = r.json()
        songs = (d.get("data") or {}).get("songs", [])
        first = songs[0] if songs else {}
        res.append("%s -> code=%s first=%s / %s (n=%d)" % (
            msg.encode("unicode_escape").decode(), d.get("code"),
            (first.get("name") or "").encode("unicode_escape").decode(),
            (first.get("singer") or "").encode("unicode_escape").decode(), len(songs)))
    except Exception as e:
        res.append("%s -> ERR %r" % (msg, e))
open(r"C:\xiaozhi_music\diag_yaohud_out.txt", "w", encoding="utf-8").write("\n".join(res))
print("\n".join(res))
'@ | Set-Content -Path $ps -Encoding ASCII
& $py $ps
