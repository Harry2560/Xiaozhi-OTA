<#
  Public music server v14: keep up to 4 radio relay pools (LRU) so switching
  stations no longer forces an ffmpeg HLS cold start. ASCII-only.
  Downloads code package via GitHub Pages.
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$base  = "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
$app   = "C:\xiaozhi_music\app"
$zip   = Join-Path $env:TEMP "slim_v14.zip"
$want  = "8f9bab11601b89881a04a6feda540317c86bea2033f11f68324088515a2b73d9"
$log   = "C:\xiaozhi_music\fix_v14_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v14 start ==="

Say "[1/5] Download code package..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --connect-timeout 15 --max-time 60 -o $zip "$base/slim_v14.zip`?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 30000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 2
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/5] Verify patch content..."
$tmp = Join-Path $env:TEMP "slim_v14_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$src = Join-Path $tmp "app\music_server.py"
if(-not(Test-Path $src)){ throw "music_server.py missing in package" }
$text = [System.IO.File]::ReadAllText($src)
if(-not $text.Contains('MAX_RELAY_POOLS = 4')){ throw "package missing v14 multi-pool patch" }
if(-not $text.Contains('-nostdin", "-fflags", "nobuffer"')){ throw "package missing v13 radio command (downgrade?)" }
Say "  v14 + v13 markers present"

Say "[3/5] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[4/5] Overwrite code..."
Copy-Item -Force $src (Join-Path $app "music_server.py")
$pc = Join-Path $app "__pycache__"
if(Test-Path $pc){ Remove-Item -Recurse -Force $pc }
Say "  music_server.py updated"

Say "[5/5] Restart services..."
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
Say "=== fix_v14 done ==="
