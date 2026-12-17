<#
  公网 music server v21: 新增手机公网放行页 /unlock?k=<口令>。
  浏览器(4G/5G)打开口令页，输入设备 MAC 点一下即放行(paywall/unlock)，
  写入 paywall_paid.json 持久化，设备 2 秒内解锁。口令默认 DeskBox2026
  (服务器环境变量 UNLOCK_KEY 可覆盖)。
  只覆盖 music_server.py + 重启，不动环境变量/防火墙/frps。
  用法：云助手 PowerShell 执行
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$sources = @(
  "https://cdn.jsdelivr.net/gh/Harry2560/Xiaozhi-OTA@main/server_deploy",
  "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
)
$app  = "C:/xiaozhi_music/app"
$zip  = Join-Path $env:TEMP "slim_v21.zip"
$want = "1aad8d0dae88726c2fce5d60c922bf8f2dbab2d282b48ff225b90b6d9ec92f3f"
$log  = "C:/xiaozhi_music/fix_v21_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v21 start ==="

Say "[1/5] Download v21 patch..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  $src = $sources[(($i-1) % $sources.Count)]
  & curl.exe -s -L --connect-timeout 10 --max-time 60 -o $zip "$src/slim_v21.zip?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 20000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 2
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/5] Verify patch content..."
$tmp = Join-Path $env:TEMP "slim_v21_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$srcfile = Join-Path $tmp "app\music_server.py"
$text = [System.IO.File]::ReadAllText($srcfile)
if(-not $text.Contains('/paywall/unlock')){ throw "package missing v21 unlock route" }
if(-not $text.Contains('UNLOCK_KEY')){ throw "package missing v21 unlock key" }
Say "  v21 markers present"

Say "[3/5] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep 2

Say "[4/5] Overwrite music_server.py..."
Copy-Item -Force $srcfile (Join-Path $app "music_server.py")
$pc = Join-Path $app "__pycache__"
if(Test-Path $pc){ Remove-Item -Recurse -Force $pc }
Say "  updated"

Say "[5/5] Restart + verify..."
$pyw="C:/Program Files/Python311/pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:/Program Files/Python311/python.exe" }
Push-Location $app
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory $app -WindowStyle Hidden
Start-Sleep 3
Start-Process -FilePath $pyw -ArgumentList "watchdog.py" -WorkingDirectory $app -WindowStyle Hidden
Pop-Location
Start-Sleep 6
$r = & curl.exe -s --max-time 5 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
$u = & curl.exe -s -o NUL -w "%{http_code}" --max-time 8 "http://127.0.0.1:2233/unlock?k=DeskBox2026"
Say "  unlock page http: $u (expect 200)"
Say "=== fix_v21 done ==="
