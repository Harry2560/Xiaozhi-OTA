<#
  Public music server v16: reject 30s trial clips as full songs.
  - drop transcoded audio <=35s (Netease trial URL for VIP/unlicensed songs)
  - cached mp3 <600KB or <=35s treated as trial, skip to find full version
  - keep v15 stall-detection/kill-ffmpeg + v14 4-pool + v13 radio cmd
  ASCII-only script (Chinese only inside downloaded code). Downloads via GitHub Pages.
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$base  = "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
$app   = "C:\xiaozhi_music\app"
$zip   = Join-Path $env:TEMP "slim_v16.zip"
$want  = "3b1c7b2722ccce417e76defb30894a73b21fbd254160c8bbd4717e0cf947a3d4"
$log   = "C:\xiaozhi_music\fix_v16_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v16 start ==="

Say "[1/6] Download code package..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --connect-timeout 15 --max-time 60 -o $zip "$base/slim_v16.zip?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 30000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 2
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/6] Verify patch content..."
$tmp = Join-Path $env:TEMP "slim_v16_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$src = Join-Path $tmp "app\music_server.py"
if(-not(Test-Path $src)){ throw "music_server.py missing in package" }
$text = [System.IO.File]::ReadAllText($src)
if(-not $text.Contains('hit_sz < 600000')){ throw "package missing 30s-trial size filter" }
if(-not $text.Contains('0 < dur <= 35')){ throw "package missing 30s-trial duration filter" }
if(-not $text.Contains('out_q.get(timeout=0.5)')){ throw "package missing v15 stall-detection patch" }
if(-not $text.Contains('proc.kill()')){ throw "package missing v15 zombie-kill patch" }
if(-not $text.Contains('MAX_RELAY_POOLS = 4')){ throw "package missing v14 multi-pool patch" }
Say "  v16 + v15 + v14 markers present"

Say "[3/6] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[4/6] Overwrite code + purge 30s trial cache..."
Copy-Item -Force $src (Join-Path $app "music_server.py")
$pc = Join-Path $app "__pycache__"
if(Test-Path $pc){ Remove-Item -Recurse -Force $pc }
Say "  music_server.py updated"
# purge polluted 30s trial cache (netease trial is exactly 481196 bytes < 600KB); keep meta/lyrics
$cache = Join-Path $app "cache128rail4"
$purged = 0
if(Test-Path $cache){
  Get-ChildItem -Path $cache -Filter *.mp3 | ForEach-Object {
    if($_.Length -lt 600000){ Remove-Item -Force $_.FullName; $purged++ }
  }
}
Say "  purged $purged 30s-trial mp3 cache files"

Say "[5/6] Restart services..."
$pyw="C:\Program Files\Python311\pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:\Program Files\Python311\python.exe" }
Push-Location $app
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory $app -WindowStyle Hidden
Start-Sleep 3
Start-Process -FilePath $pyw -ArgumentList "watchdog.py" -WorkingDirectory $app -WindowStyle Hidden
Pop-Location
Start-Sleep 6

Say "[6/6] Verify..."
$r = & curl.exe -s --max-time 8 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
Say "=== fix_v16 done ==="
