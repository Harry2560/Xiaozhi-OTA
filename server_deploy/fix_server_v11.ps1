<#
  Public music server v9: install anti-mirror code fix + clear target caches.
  ASCII-only. Downloads via GitHub Pages.
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$base  = "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
$app   = "C:\xiaozhi_music\app"
$cache = Join-Path $app "cache128rail4"
$zip   = Join-Path $env:TEMP "slim_v11.zip"
$want  = "ef6081b2e344ae81e6bb182d7e2c931238f16a0f6a351329388aa005d30ce504"
$log   = "C:\xiaozhi_music\fix_v11_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v11 start ==="

Say "[1/5] Download code package..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --connect-timeout 15 --max-time 60 -o $zip "$base/slim_v11.zip`?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 50000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 2
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/5] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[3/5] Overwrite code + clear target caches..."
$tmp = Join-Path $env:TEMP "slim_v11_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$srcApp = Join-Path $tmp "app"
$overwrite = @("music_server.py","netease_login.py","watchdog.py","autostart.py","public_tunnel.py","detach_child.py","mid_layer.py","requirements.txt","_all_stations.json")
foreach($f in $overwrite){
  $s=Join-Path $srcApp $f; $d=Join-Path $app $f
  if(Test-Path $s){ Copy-Item -Force $s $d; Say "  updated $f" }
}

$py="C:\Program Files\Python311\python.exe"
$ps=Join-Path $env:TEMP "clear_t.py"
@'
# -*- coding: utf-8 -*-
import os, json
cache = r"C:\xiaozhi_music\app\cache128rail4"
targets = ["\u6674\u5929", "\u4e03\u91cc\u9999", "\u591c\u66f2", "\u9752\u82b1\u74f7", "\u7a3b\u9999"]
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
'@ | Set-Content -Path $ps -Encoding ASCII
& $py $ps

Say "[4/5] Restart services..."
$pc = Join-Path $app "__pycache__"
if(Test-Path $pc){ Remove-Item -Recurse -Force $pc; Say "  pycache removed" }
$pyw="C:\Program Files\Python311\pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:\Program Files\Python311\python.exe" }
Push-Location $app
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory $app -WindowStyle Hidden
Start-Sleep 3
Start-Process -FilePath $pyw -ArgumentList "watchdog.py" -WorkingDirectory $app -WindowStyle Hidden
Pop-Location
Start-Sleep 6
$r = & curl.exe -s --max-time 8 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
Say "=== fix_v11 done ==="
