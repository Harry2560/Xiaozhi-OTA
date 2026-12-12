<#
  续传版：从已下载的 zip 继续，p05 开始换源重试
#>
$ErrorActionPreference="Stop"
$ProgressPreference="SilentlyContinue"
$dir="C:/xiaozhi_music"
$zip=Join-Path $env:TEMP "xiaozhi_deploy.zip"
$want="a175bc9be5cf586dfea67abb145f93a681a0bdb1eda41d7444c25b704dd6005e"
$partSize=15*1024*1024
$baseJsd="https://cdn.jsdelivr.net/gh/Harry2560/Xiaozhi-OTA@main/server_deploy"
$baseRaw="https://raw.githubusercontent.com/Harry2560/Xiaozhi-OTA/main/server_deploy"
function Say($m){Write-Host $m}

# 算已下载多少块
$have=0
if(Test-Path $zip){$have=[int][math]::Floor((Get-Item $zip).Length/$partSize)}
Say "已有 $have 块 ($([math]::Round((Get-Item $zip).Length/1MB,1))MB)，从 p$('{0:D2}' -f $have) 继续"
if($have -ge 10){Say "已完整，跳过下载"}

$fs=New-Object System.IO.FileStream($zip,[System.IO.FileMode]::Append)
for($i=$have;$i -lt 10;$i++){
  $name="p{0:D2}.bin" -f $i
  $tmp=Join-Path $env:TEMP $name
  $ok=$false
  for($try=1;$try -le 12 -and -not $ok;$try++){
    Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    # 交替用 jsDelivr / raw.githubusercontent，加随机参数绕开坏 CDN 节点
    if($try % 2 -eq 1){ $u="$baseJsd/$name`?v=$try" } else { $u="$baseRaw/$name`?v=$try" }
    try{
      & curl.exe -s -L --retry 1 --connect-timeout 15 --max-time 90 -o $tmp $u
      $len=0; if(Test-Path $tmp){$len=(Get-Item $tmp).Length}
      if($LASTEXITCODE -eq 0 -and $len -gt 0 -and $len -le $partSize){$ok=$true}
    }catch{}
    if(-not $ok){Say "  $name 第 $try 次失败 (源:$($u.Substring(0,25)))，重试";Start-Sleep 2}
  }
  if(-not $ok){$fs.Close();throw "下载 $name 失败"}
  $b=[System.IO.File]::ReadAllBytes($tmp);$fs.Write($b,0,$b.Length);Remove-Item $tmp -Force
  Say ("  {0} ok ({1:N1}MB)" -f $name,($b.Length/1MB))
}
$fs.Close()

Say "[3/6] 校验 SHA256 ..."
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){throw "SHA256 不匹配 got=$hash want=$want"}
Say "  校验通过"

Say "[4/6] 解压 + 装依赖 ..."
if(Test-Path "$dir\app"){Remove-Item -Recurse -Force "$dir\app"}
Expand-Archive -Path $zip -DestinationPath $dir -Force
Remove-Item $zip -Force
$app=Join-Path $dir "app"
if(-not(Test-Path "$app\music_server.py")){throw "找不到 app\music_server.py"}
$pyexe="C:/Program Files/Python311/python.exe"
$pyw="C:/Program Files/Python311/pythonw.exe"; if(-not(Test-Path $pyw)){$pyw=$pyexe}
Push-Location $app
& $pyexe -m pip install --disable-pip-version-check -r requirements.txt 2>&1 | Out-Null
Pop-Location
Say "  依赖就绪"

Say "[5/6] 防火墙 + 自启 ..."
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

Say "[6/6] 启动 + 自检 ..."
Get-Process -Name python,pythonw -ErrorAction SilentlyContinue |
  Where-Object {$_.Path -and $_.Path.StartsWith($dir,[StringComparison]::OrdinalIgnoreCase)} |
  Stop-Process -Force -ErrorAction SilentlyContinue
Start-Process -FilePath "cmd.exe" -ArgumentList "/c","`"$run`"" -WindowStyle Hidden
$ping=$null
for($i=0;$i -lt 20;$i++){try{$ping=Invoke-RestMethod -Uri "http://127.0.0.1:2233/ping" -TimeoutSec 3;break}catch{Start-Sleep 3}}
if(-not $ping){throw "服务没起来，看 $app\server.log"}
Say "  /ping OK"
try{
  $hot=Invoke-RestMethod -Uri "http://127.0.0.1:2233/hot" -TimeoutSec 30
  $n=0;if($hot.songs){$n=$hot.songs.Count}elseif($hot -is [array]){$n=$hot.Count}
  Say "  /hot 歌曲数=$n"
}catch{Say "  /hot 异常: $($_.Exception.Message)"}
Say "=== DONE ==="
