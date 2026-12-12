<#
  Public music server v10: force clean restart (kill all py, delete pycache).
  ASCII-only.
#>
$ErrorActionPreference = "Stop"
$app = "C:\xiaozhi_music\app"
$log = "C:\xiaozhi_music\fix_v10_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v10 start ==="

Say "[1/4] Verify code has anti-mirror fix..."
$has = Select-String -Path (Join-Path $app "music_server.py") -Pattern "antiserver.kuwo.cn" -Quiet
Say "  anti-mirror in code: $has"
if(-not $has){ throw "code not updated - abort" }

Say "[2/4] Kill ALL python processes and watchdog..."
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'python' } | ForEach-Object {
  Say "  kill pid=$($_.ProcessId) $($_.Name)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
# disable watchdog temporarily so it does not resurrect old code
$wd = Join-Path $app "watchdog.py"
if(Test-Path $wd){ Rename-Item -Path $wd -NewName "watchdog.py.off" -Force -ErrorAction SilentlyContinue; Say "  watchdog disabled" }
Start-Sleep 3

Say "[3/4] Delete pycache..."
$pc = Join-Path $app "__pycache__"
if(Test-Path $pc){ Remove-Item -Recurse -Force $pc; Say "  pycache removed" } else { Say "  no pycache" }

Say "[4/4] Start fresh service..."
$pyw="C:\Program Files\Python311\pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:\Program Files\Python311\python.exe" }
Push-Location $app
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory $app -WindowStyle Hidden
Start-Sleep 6
Pop-Location
$r = & curl.exe -s --max-time 8 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
# re-enable watchdog for next boot
if(Test-Path "$wd.off"){ Rename-Item -Path "$wd.off" -NewName "watchdog.py" -Force -ErrorAction SilentlyContinue; Say "  watchdog re-enabled" }
Say "=== fix_v10 done ==="
