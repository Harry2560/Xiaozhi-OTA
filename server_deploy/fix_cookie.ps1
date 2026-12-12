<#
  Sync fresh VIP netease cookie to public server + clear target caches + restart.
  ASCII-only. Cookie embedded as base64.
#>
$ErrorActionPreference = "Stop"
$app = "C:/xiaozhi_music/app"
$log = "C:/xiaozhi_music/fix_cookie_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_cookie start ==="

Say "[1/4] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[2/4] Write new VIP cookie..."
$py = "C:/Program Files/Python311/python.exe"
$ps2 = Join-Path $env:TEMP "write_cookie.py"
@'
# -*- coding: utf-8 -*-
import base64, json
b64 = "eyJjb29raWUiOiAib3M9cGM7IGFwcHZlcj0yLjEwLjEzOyBNVVNJQ19VPTAwNjZGQzU1MzRFOTUxREU1NEMzMTVBMkFEQzMzNTUyOTMzMzdBNTBFNzZEQUI0QjEwNDZDRDFFQjU4RjIyMTJDQTQyQzRCRTAxRDU5OENFOTEwODc4N0E5OTREM0IxQzgwNDZGN0JGNjY0NDFCOTQzQUMzNkFCNkRBMURCMjhFN0Y4QjlERTg5OThGMzUzMTJBMzk4OEVCNEY4MDRGQzVFNDYwN0VDRTA5RjIwQkI3RjZCQzFFNzlBRTZDMTUzOUZFMDA1NzYyREE3Mzc0OUY5OENCREFDQjJGRjBGRjA0RDY5MzlCQjI3MUExOTQwMUVEODk0MUM2MUYxNEQyMzU1NzM0NjVCODYwMzg4QkVERDhENjdCRDU2MkRERUJFNEMwNDVCMENDQ0E2OEFDQ0UxOTFBN0NEM0EwMTE2NzJGNDVGQkVBMkZCRTlGRUE0ODlEOTgwODk1QTkwNThDODdFQTZCQzlGMUM5NUYzOTQ0ODgxMkExMDRBNzVGMUJDMzU0OUREOTJDRkRFREMyQUQ2MzM0N0QxREMxQTEzNEREOTI5N0RGRDNDREYzNDhBQjNGQTg1ODA3MDJBQjIwRDkzQzFDMDI2RUEyMzgyRjE0NkM2QTg2NTIxRTRCM0E2MUYwNDg4MjgxRjU2MDM0RUE3NUZCMUE3N0E3RDQ0Q0NEQUU1RTdGRDhFNEU2QjQ2MUE0NEMwNzU1MjVERjk5NjA3RTAxNUY5OEFGNDQwREJFRDdBM0E0RjVDM0Q2QjlDMkFFRjMxMDYwRTY3MUFCOTcyMUQ3MDE3NDI4OTI1NkVDRDQ5MjI1RDYwQkU1NzcwQjE1RDcyMzk1ODVGNzdFMjk4MzVBNEFGRDIwOTg1M0M3RjcyNDE4Njg1M0IwRjEzQUY0OTU1Njk5MEYwMURFNDFGMzQ3ODk0MDRENEIxQUZGRUYwRTk4MjUzNTBCNEY5RTFEREQwQzVFQ0QzRDBBNjYxOTsgX19jc3JmPTg5MDkxZTllZTBkZWE2NWNkNWI0NTRjMGU0OTQ1NjRmIiwgIm5pY2tuYW1lIjogIiIsICJhdCI6ICIyMDI2LTEyLTEyIDIwOjU5OjQ0In0="
d = json.loads(base64.b64decode(b64).decode("utf-8"))
open(r"C:/xiaozhi_music/app/netease_cookie.json", "w", encoding="utf-8").write(
    json.dumps(d, ensure_ascii=False, indent=2))
ui_cookie = d.get("cookie", "")
print("cookie written, len=", len(ui_cookie))
'@ -replace 'eyJjb29raWUiOiAib3M9cGM7IGFwcHZlcj0yLjEwLjEzOyBNVVNJQ19VPTAwNjZGQzU1MzRFOTUxREU1NEMzMTVBMkFEQzMzNTUyOTMzMzdBNTBFNzZEQUI0QjEwNDZDRDFFQjU4RjIyMTJDQTQyQzRCRTAxRDU5OENFOTEwODc4N0E5OTREM0IxQzgwNDZGN0JGNjY0NDFCOTQzQUMzNkFCNkRBMURCMjhFN0Y4QjlERTg5OThGMzUzMTJBMzk4OEVCNEY4MDRGQzVFNDYwN0VDRTA5RjIwQkI3RjZCQzFFNzlBRTZDMTUzOUZFMDA1NzYyREE3Mzc0OUY5OENCREFDQjJGRjBGRjA0RDY5MzlCQjI3MUExOTQwMUVEODk0MUM2MUYxNEQyMzU1NzM0NjVCODYwMzg4QkVERDhENjdCRDU2MkRERUJFNEMwNDVCMENDQ0E2OEFDQ0UxOTFBN0NEM0EwMTE2NzJGNDVGQkVBMkZCRTlGRUE0ODlEOTgwODk1QTkwNThDODdFQTZCQzlGMUM5NUYzOTQ0ODgxMkExMDRBNzVGMUJDMzU0OUREOTJDRkRFREMyQUQ2MzM0N0QxREMxQTEzNEREOTI5N0RGRDNDREYzNDhBQjNGQTg1ODA3MDJBQjIwRDkzQzFDMDI2RUEyMzgyRjE0NkM2QTg2NTIxRTRCM0E2MUYwNDg4MjgxRjU2MDM0RUE3NUZCMUE3N0E3RDQ0Q0NEQUU1RTdGRDhFNEU2QjQ2MUE0NEMwNzU1MjVERjk5NjA3RTAxNUY5OEFGNDQwREJFRDdBM0E0RjVDM0Q2QjlDMkFFRjMxMDYwRTY3MUFCOTcyMUQ3MDE3NDI4OTI1NkVDRDQ5MjI1RDYwQkU1NzcwQjE1RDcyMzk1ODVGNzdFMjk4MzVBNEFGRDIwOTg1M0M3RjcyNDE4Njg1M0IwRjEzQUY0OTU1Njk5MEYwMURFNDFGMzQ3ODk0MDRENEIxQUZGRUYwRTk4MjUzNTBCNEY5RTFEREQwQzVFQ0QzRDBBNjYxOTsgX19jc3JmPTg5MDkxZTllZTBkZWE2NWNkNWI0NTRjMGU0OTQ1NjRmIiwgIm5pY2tuYW1lIjogIiIsICJhdCI6ICIyMDI2LTEyLTEyIDIwOjU5OjQ0In0=', 'eyJjb29raWUiOiAib3M9cGM7IGFwcHZlcj0yLjEwLjEzOyBNVVNJQ19VPTAwNjZGQzU1MzRFOTUxREU1NEMzMTVBMkFEQzMzNTUyOTMzMzdBNTBFNzZEQUI0QjEwNDZDRDFFQjU4RjIyMTJDQTQyQzRCRTAxRDU5OENFOTEwODc4N0E5OTREM0IxQzgwNDZGN0JGNjY0NDFCOTQzQUMzNkFCNkRBMURCMjhFN0Y4QjlERTg5OThGMzUzMTJBMzk4OEVCNEY4MDRGQzVFNDYwN0VDRTA5RjIwQkI3RjZCQzFFNzlBRTZDMTUzOUZFMDA1NzYyREE3Mzc0OUY5OENCREFDQjJGRjBGRjA0RDY5MzlCQjI3MUExOTQwMUVEODk0MUM2MUYxNEQyMzU1NzM0NjVCODYwMzg4QkVERDhENjdCRDU2MkRERUJFNEMwNDVCMENDQ0E2OEFDQ0UxOTFBN0NEM0EwMTE2NzJGNDVGQkVBMkZCRTlGRUE0ODlEOTgwODk1QTkwNThDODdFQTZCQzlGMUM5NUYzOTQ0ODgxMkExMDRBNzVGMUJDMzU0OUREOTJDRkRFREMyQUQ2MzM0N0QxREMxQTEzNEREOTI5N0RGRDNDREYzNDhBQjNGQTg1ODA3MDJBQjIwRDkzQzFDMDI2RUEyMzgyRjE0NkM2QTg2NTIxRTRCM0E2MUYwNDg4MjgxRjU2MDM0RUE3NUZCMUE3N0E3RDQ0Q0NEQUU1RTdGRDhFNEU2QjQ2MUE0NEMwNzU1MjVERjk5NjA3RTAxNUY5OEFGNDQwREJFRDdBM0E0RjVDM0Q2QjlDMkFFRjMxMDYwRTY3MUFCOTcyMUQ3MDE3NDI4OTI1NkVDRDQ5MjI1RDYwQkU1NzcwQjE1RDcyMzk1ODVGNzdFMjk4MzVBNEFGRDIwOTg1M0M3RjcyNDE4Njg1M0IwRjEzQUY0OTU1Njk5MEYwMURFNDFGMzQ3ODk0MDRENEIxQUZGRUYwRTk4MjUzNTBCNEY5RTFEREQwQzVFQ0QzRDBBNjYxOTsgX19jc3JmPTg5MDkxZTllZTBkZWE2NWNkNWI0NTRjMGU0OTQ1NjRmIiwgIm5pY2tuYW1lIjogIiIsICJhdCI6ICIyMDI2LTEyLTEyIDIwOjU5OjQ0In0=' | Set-Content -Path $ps2 -Encoding ASCII
& $py $ps2

Say "[3/4] Clear target song caches..."
$ps3 = Join-Path $env:TEMP "clear_c2.py"
@'
# -*- coding: utf-8 -*-
import os, json
cache = r"C:/xiaozhi_music/app/cache128rail4"
targets = ["\u6674\u5929", "\u4e03\u91cc\u9999", "\u591c\u66f2", "\u9752\u82b1\u74f7", "\u7a3b\u9999", "\u51e1\u4eba\u4e4b\u8def", "\u6f14\u5458", "\u5149\u5e74\u4e4b\u5916"]
n = 0
for fn in os.listdir(cache):
    if not fn.endswith(".meta"):
        continue
    try:
        meta = json.load(open(os.path.join(cache, fn), encoding="utf-8"))
    except Exception:
        continue
    if (meta.get("title") or "").strip() in targets:
        base = fn[:-5]
        for ext in (".mp3", ".meta", ".lrc"):
            p = os.path.join(cache, base + ext)
            if os.path.exists(p):
                os.remove(p)
        n += 1
print("cleared", n)
'@ | Set-Content -Path $ps3 -Encoding ASCII
& $py $ps3

Say "[4/4] Restart services..."
$pyw="C:/Program Files/Python311/pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:/Program Files/Python311/python.exe" }
Push-Location $app
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory $app -WindowStyle Hidden
Start-Sleep 3
Start-Process -FilePath $pyw -ArgumentList "watchdog.py" -WorkingDirectory $app -WindowStyle Hidden
Pop-Location
Start-Sleep 6
$r = & curl.exe -s --max-time 8 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
Say "=== fix_cookie done ==="
