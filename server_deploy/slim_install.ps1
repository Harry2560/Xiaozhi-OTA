<#
  精简安装：只装代码(97KB)，服务启动后自动预热热歌
#>
$ErrorActionPreference="Stop"
$ProgressPreference="SilentlyContinue"
$base="https://raw.githubusercontent.com/Harry2560/Xiaozhi-OTA/main/server_deploy"
$dir="C:/xiaozhi_music"
$zip=Join-Path $env:TEMP "slim.zip"
$want="14827d4d3031b1a1212a13b2c99011a0e18c942524148f7d9c5369b2989eba94"
function Say($m){Write-Host $m}

Say "[1/5] 下载精简包 (97KB) ..."
for($try=1;$try -le 8;$try++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --retry 1 --connect-timeout 15 --max-time 60 -o $zip "$base/slim.zip`?v=$try"
  $len=0;if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 50000){Say "  下载 $len 字节";break}
  Say "  第 $try 次失败，重试";Start-Sleep 2
}
if((Get-Item $zip).Length -lt 50000){throw "下载失败"}
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){throw "SHA256 不匹配"}
Say "  校验通过"

Say "[2/5] 解压 ..."
if(Test-Path "$dir\app"){Remove-Item -Recurse -Force "$dir\app"}
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Expand-Archive -Path $zip -DestinationPath $dir -Force
$app=Join-Path $dir "app"
if(-not(Test-Path "$app\music_server.py")){throw "找不到 music_server.py"}

Say "[3/5] 依赖 ..."
$pyexe="C:/Program Files/Python311/python.exe"
$pyw="C:/Program Files/Python311/pythonw.exe";if(-not(Test-Path $pyw)){$pyw=$pyexe}
Push-Location $app
& $pyexe -m pip install --disable-pip-version-check -r requirements.txt 2>&1 | Out-Null
Pop-Location
Say "  就绪"

Say "[4/5] 防火墙 + 自启 ..."
try{
  if(-not(Get-NetFirewallRule -DisplayName "MusicServer2233" -ErrorAction SilentlyContinue)){
    New-NetFirewallRule -DisplayName "MusicServer2233" -Direction Inbound -Protocol TCP -LocalPort 2233 -Action Allow -Profile Any | Out-Null
  }
  Say "  防火墙 OK"
}catch{Say "  防火墙失败: $($_.Exception.Message)"}
$run=Join-Path $app "run_server.cmd"
@"
@echo off
cd /d "%~dp0"
set PORT=2233
start "" /min "$pyw" music_server.py
timeout /t 3 >nul
start "" /min "$pyw" watchdog.py
"@ | Set-Content -Path $run -Encoding OEM
try{
  & schtasks /delete /tn "XiaozhiMusicServer" /f 2>$null | Out-Null
  & schtasks /create /tn "XiaozhiMusicServer" /sc onstart /ru SYSTEM /tr "cmd /c `"$run`"" /f | Out-Null
  Say "  自启 OK"
}catch{Say "  自启失败: $($_.Exception.Message)"}

Say "[5/5] 启动 + 自检 ..."
Get-Process -Name python,pythonw -ErrorAction SilentlyContinue |
  Where-Object {$_.Path -and $_.Path.StartsWith($dir,[StringComparison]::OrdinalIgnoreCase)} |
  Stop-Process -Force -ErrorAction SilentlyContinue
Start-Process -FilePath "cmd.exe" -ArgumentList "/c","`"$run`"" -WindowStyle Hidden
$ping=$null
for($i=0;$i -lt 20;$i++){try{$ping=Invoke-RestMethod -Uri "http://127.0.0.1:2233/ping" -TimeoutSec 3;break}catch{Start-Sleep 3}}
if(-not $ping){throw "服务没起来，看 $app\server.log"}
Say "  /ping OK"
Say "=== DONE ==="
Say "注意: 热歌缓存为空，服务正在后台预热(每首20~30秒)，约10分钟后 /hot 才有歌"
