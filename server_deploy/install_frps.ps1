<#
  阿里云服务器 frps 安装 + music_server 走 frp 隧道（方向2 落地 v18）
  用法：云助手 PowerShell 执行（管理员）

  架构：
    家宽 frpc(172.17.3.188) --TCP--> 阿里云 frps(本机:7000)
    frps 在本机回环 22330 暴露家宽 music_server:2233
    阿里云 music_server 的 NGROK_UPSTREAM 改为 http://127.0.0.1:22330
    设备 -> 阿里云 2233 -> music_server -> 127.0.0.1:22330 -> frp 隧道 -> 家宽拉 qingting
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$sources = @(
  "https://cdn.jsdelivr.net/gh/Harry2560/Xiaozhi-OTA@main/server_deploy",
  "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
)
$base = $sources[0]
$dir   = "C:/frp"
$zip   = Join-Path $env:TEMP "frps_deploy.zip"
$want  = "0f0f85e6baeca5e6d2e4997e696329edc81575dd35c09eefc4ea4009ae2b6a45"
$log   = "C:/frp/install_frps.log"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Set-Content -Path $log -Value "=== install_frps start ==="

Say "[1/6] Download frps package..."
$ok=$false
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  $src = $sources[(($i-1) % $sources.Count)]
  & curl.exe -s -L --connect-timeout 10 --max-time 60 -o $zip "$src/frps_deploy.zip?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 1000000){ Say "  downloaded $len bytes"; $ok=$true; break }
  Say "  attempt $i got $len, retry"; Start-Sleep 3
}
if(-not $ok){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/6] Extract frps..."
$tmp = Join-Path $env:TEMP "frps_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
Copy-Item -Force (Join-Path $tmp "frps.exe") (Join-Path $dir "frps.exe")
Copy-Item -Force (Join-Path $tmp "frps.toml") (Join-Path $dir "frps.toml")
Say "  frps.exe + frps.toml -> $dir"

Say "[3/6] Firewall allow TCP 7000 (frpc->frps)..."
$rule = Get-NetFirewallRule -DisplayName "frps-7000" -ErrorAction SilentlyContinue
if(-not $rule){
  New-NetFirewallRule -DisplayName "frps-7000" -Direction Inbound -Protocol TCP -LocalPort 7000 -Action Allow | Out-Null
  Say "  firewall rule added"
} else { Say "  firewall rule exists" }

Say "[4/6] Register autostart scheduled task..."
$action = New-ScheduledTaskAction -Execute "C:/frp/frps.exe" -Argument "-c C:/frp/frps.toml" -WorkingDirectory "C:/frp"
$trigger = New-ScheduledTaskTrigger -AtStartup
$settings = New-ScheduledTaskSettingsSet -RestartCount 999 -RestartInterval (New-TimeSpan -Seconds 30) -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName "frps" -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
Say "  task frps registered"

Say "[5/6] Stop old music_server + start frps + set NGROK_UPSTREAM..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep 2
Start-Process -FilePath "C:/frp/frps.exe" -ArgumentList "-c C:/frp/frps.toml" -WorkingDirectory "C:/frp" -WindowStyle Hidden
[Environment]::SetEnvironmentVariable("NGROK_UPSTREAM", "http://127.0.0.1:22330", "Machine")
$env:NGROK_UPSTREAM = "http://127.0.0.1:22330"
Say "  NGROK_UPSTREAM=http://127.0.0.1:22330"

Say "[6/6] Restart music_server + verify..."
$pyw="C:/Program Files/Python311/pythonw.exe"
if(-not(Test-Path $pyw)){ $pyw="C:/Program Files/Python311/python.exe" }
$app="C:/xiaozhi_music/app"
Push-Location $app
Start-Process -FilePath $pyw -ArgumentList "music_server.py" -WorkingDirectory $app -WindowStyle Hidden
Start-Sleep 3
Start-Process -FilePath $pyw -ArgumentList "watchdog.py" -WorkingDirectory $app -WindowStyle Hidden
Pop-Location
Start-Sleep 6
$r = & curl.exe -s --max-time 5 "http://127.0.0.1:2233/ping"
Say "  ping: $r"
$b = & curl.exe -s --max-time 5 -o NUL -w "%{size_download}" "http://127.0.0.1:2233/radio/hls?src=https%3A%2F%2Fls.qingting.fm%2Flive%2F20210236%2F64k.m3u8"
Say "  radio 5s bytes: $b (expect >= 20000)"
Say "=== install_frps done ==="
