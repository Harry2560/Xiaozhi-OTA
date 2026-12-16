<#
  Public music server v17: rate-limited radio sources (qingting/qtfm/radio.cn)
  now relay through self-hosted ngrok tunnel instead of direct (0.6~1.7KB/s).
  - music_server.py sets NGROK_UPSTREAM (Machine env) -> /radio/hls forwards
    qingting/qtfm/radio.cn to ngrok upstream, byte-passthrough (no re-transcode)
  - home-broadband machine (ngrok agent host) keeps NGROK_UPSTREAM empty ->
    direct transcode (it pulls qingting fast), no self-loop
  ASCII-only script. Downloads via GitHub Pages.
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$base  = "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
$app   = "C:\xiaozhi_music\app"
$zip   = Join-Path $env:TEMP "slim_v17.zip"
$want  = "d9af02d2d184fd01037f88af29552acfb26cfcbedd5d2963622f56d2b80bdede"
$ngrok = "https://property-unblock-juncture.ngrok-free.dev"
$log   = "C:\xiaozhi_music\fix_v17_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v17 start ==="

Say "[1/6] Download code package..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --connect-timeout 15 --max-time 60 -o $zip "$base/slim_v17.zip?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 30000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 2
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/6] Verify patch content..."
$tmp = Join-Path $env:TEMP "slim_v17_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$src = Join-Path $tmp "app\music_server.py"
if(-not(Test-Path $src)){ throw "music_server.py missing in package" }
$text = [System.IO.File]::ReadAllText($src)
if(-not $text.Contains('_is_rate_limited_upstream')){ throw "package missing rate-limit detector" }
if(-not $text.Contains('_radio_pump_raw_pool')){ throw "package missing raw passthrough pool" }
if(-not $text.Contains('Ngrok-Skip-Browser-Warning')){ throw "package missing ngrok skip-warning header" }
if(-not $text.Contains('NGROK_UPSTREAM and _is_rate_limited_upstream')){ throw "package missing disabled-by-default guard" }
if(-not $text.Contains('os.environ.get("NGROK_UPSTREAM", "")')){ throw "package missing empty default" }
Say "  v17 markers present"

Say "[3/6] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[4/6] Overwrite code + set NGROK_UPSTREAM..."
Copy-Item -Force $src (Join-Path $app "music_server.py")
$pc = Join-Path $app "__pycache__"
if(Test-Path $pc){ Remove-Item -Recurse -Force $pc }
Say "  music_server.py updated"
# Machine-level env so both this boot and the scheduled-task boot inherit it
[Environment]::SetEnvironmentVariable("NGROK_UPSTREAM", $ngrok, "Machine")
$env:NGROK_UPSTREAM = $ngrok
Say "  NGROK_UPSTREAM=$ngrok"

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
$r = & curl.exe -s --max-time 5 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
# rate-limited source through ngrok relay: expect ~8KB/s (>=20000 over 5s)
$b = & curl.exe -s --max-time 5 -o NUL -w "%{size_download}" "http://127.0.0.1:2233/radio/hls?src=https%3A%2F%2Fls.qingting.fm%2Flive%2F20210236%2F64k.m3u8"
Say "  radio 5s bytes: $b (expect >= 20000)"
Say "=== fix_v17 done ==="
