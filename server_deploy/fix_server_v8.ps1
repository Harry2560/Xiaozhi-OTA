<#
  Public music server: remove ALL cached versions of target songs by meta title,
  so next play re-searches yaohud and gets the genuine version.
  ASCII-only wrapper; python does the UTF-8 title matching.
#>
$ErrorActionPreference = "Stop"
$py = "C:\Program Files\Python311\python.exe"
$ps = Join-Path $env:TEMP "clear_targets.py"
@'
# -*- coding: utf-8 -*-
import os, json, time
cache = r"C:\xiaozhi_music\app\cache128rail4"
targets = ["\u6674\u5929", "\u4e03\u91cc\u9999", "\u591c\u66f2", "\u9752\u82b1\u74f7", "\u7a3b\u9999"]
removed = []
for fn in os.listdir(cache):
    if not fn.endswith(".meta"):
        continue
    try:
        meta = json.load(open(os.path.join(cache, fn), encoding="utf-8"))
    except Exception:
        continue
    title = (meta.get("title") or "").strip()
    if title in targets:
        base = fn[:-5]
        for ext in (".mp3", ".meta", ".lrc"):
            p = os.path.join(cache, base + ext)
            if os.path.exists(p):
                try:
                    os.remove(p)
                except Exception:
                    pass
        removed.append(base)
open(r"C:\xiaozhi_music\clear_targets_out.txt", "w", encoding="utf-8").write(
    "removed " + str(len(removed)) + ": " + ", ".join(removed))
print("removed", len(removed), removed)
'@ | Set-Content -Path $ps -Encoding ASCII
& $py $ps

Write-Host "[2/3] Restart services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2
$pyw="C:\Program Files\Python311\pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:\Program Files\Python311\python.exe" }
Push-Location "C:\xiaozhi_music\app"
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory "C:\xiaozhi_music\app" -WindowStyle Hidden
Start-Sleep 3
Start-Process -FilePath $pyw -ArgumentList "watchdog.py" -WorkingDirectory "C:\xiaozhi_music\app" -WindowStyle Hidden
Pop-Location
Start-Sleep 6
$r = & curl.exe -s --max-time 8 "http://127.0.0.1:2233/ping"
Write-Host "ping: $r"
