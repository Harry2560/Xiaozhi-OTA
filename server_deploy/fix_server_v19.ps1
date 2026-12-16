<#
  公网 music server v19: NGROK_UPSTREAM/frp 中转改用直接流式透传，
  直接透传基础上加起步预缓冲(32KB/2.5s)平滑 frp 上游波动，兼顾首字节。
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
$zip  = Join-Path $env:TEMP "slim_v19.zip"
$want = "abb71c264bc2c67904520731416fe3a945aa0b49c1027bf675372b1a29fd70c7"
$log  = "C:/xiaozhi_music/fix_v19_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_v19 start ==="

Say "[1/5] Download v19 patch..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  $src = $sources[(($i-1) % $sources.Count)]
  & curl.exe -s -L --connect-timeout 10 --max-time 60 -o $zip "$src/slim_v19.zip?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 20000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 2
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/5] Verify patch content..."
$tmp = Join-Path $env:TEMP "slim_v19_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$srcfile = Join-Path $tmp "app\music_server.py"
$text = [System.IO.File]::ReadAllText($srcfile)
if(-not $text.Contains('DIRECT_PREFETCH_BYTES')){ throw "package missing v19 prefetch" }
Say "  v19 markers present"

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
$b = & curl.exe -s --max-time 8 -o NUL -w "%{size_download}" "http://127.0.0.1:2233/radio/hls?src=https%3A%2F%2Fls.qingting.fm%2Flive%2F20210236%2F64k.m3u8"
Say "  radio 8s bytes: $b (expect >= 25000)"
Say "=== fix_v19 done ==="
