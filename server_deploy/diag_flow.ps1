<#
  Diagnose actual code behavior on public server. ASCII-only output.
#>
$py = "C:\Program Files\Python311\python.exe"
$ps = Join-Path $env:TEMP "diag_flow.py"
@'
# -*- coding: utf-8 -*-
import sys, json
sys.path.insert(0, r"C:\xiaozhi_music\app")
def u(s):
    return (s or "").encode("unicode_escape").decode()
out = []
try:
    import music_server as m
    import netease_login as n
    # 1) yaohud search
    try:
        ya = m._yaohud_search("kuwo", "\u6674\u5929") or []
        out.append("YAOHUD n=%d first=%s/%s" % (
            len(ya), u(ya[0].get("name") if ya else ""), u(ya[0].get("singer") if ya else "")))
    except Exception as e:
        out.append("YAOHUD ERR " + repr(e))
    # 2) netease default search
    try:
        sr = n.search_songs("\u6674\u5929", limit=12)
        out.append("NE_DEFAULT " + ",".join(u(s.get("artist")) for s in sr.get("songs", [])[:6]))
    except Exception as e:
        out.append("NE_DEFAULT ERR " + repr(e))
    # 3) netease + origin search
    try:
        sr2 = n.search_songs("\u6674\u5929 \u5468\u6770\u4f26", limit=12)
        out.append("NE_ORIGIN " + ",".join("%s/%s" % (u(s.get("name")), u(s.get("artist"))) for s in sr2.get("songs", [])[:6]))
    except Exception as e:
        out.append("NE_ORIGIN ERR " + repr(e))
    # 4) VIP status
    try:
        ck = json.load(open(r"C:\xiaozhi_music\app\netease_cookie.json", encoding="utf-8"))
        ui = n.user_info(ck.get("cookie", ""))
        out.append("VIP=%s valid=%s" % (ui.get("vipType"), ui.get("ok")))
    except Exception as e:
        out.append("VIP ERR " + repr(e))
    # 5) find_sources result (what prepare uses)
    try:
        url, fb, meta = m.find_sources("\u6674\u5929", "")
        out.append("FIND_SRC url=%s artist=%s" % ((url or "")[:60], u(meta.get("artist"))))
    except Exception as e:
        out.append("FIND_SRC ERR " + repr(e))
except Exception as e:
    out.append("IMPORT ERR " + repr(e))
open(r"C:\xiaozhi_music\diag_flow_out.txt", "w", encoding="utf-8").write("\n".join(out))
print("\n".join(out))
'@ | Set-Content -Path $ps -Encoding ASCII
& $py $ps
