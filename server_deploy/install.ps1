<#
  小智音乐服务 - 公网服务器一键安装（jsDelivr 分卷版）
  自动装 Python + 下载部署包 + 启动 + 自检
#>
$ErrorActionPreference="Stop"
$ProgressPreference="SilentlyContinue"
$base="https://cdn.jsdelivr.net/gh/Harry2560/Xiaozhi-OTA@main/server_deploy"
$dir="C:/xiaozhi_music"
$zip=Join-Path $env:TEMP "xiaozhi_deploy.zip"
$want="a175bc9be5cf586dfea67abb145f93a681a0bdb1eda41d7444c25b704dd6005e"

function Say($m){Write-Host $m}

# ---- 1. Python ----
Say "[1/6] 检查 Python ..."
$pyexe=$null
foreach($c in @("C:/Program Files/Python311/python.exe","C:/Program Files/Python312/python.exe")){
  if(Test-Path $c){$pyexe=$c;break}
}
if(-not $pyexe){
  $c=Get-Command python -ErrorAction SilentlyContinue
  if($c){$pyexe=(& $c.Source -c "import sys;print(sys.executable)").Trim()}
}
if(-not $pyexe){
  Say "  没有 Python，自动安装 Python 3.11.9 ..."
  $inst=Join-Path $env:TEMP "python311.exe"
  & curl.exe -s -L --retry 3 --connect-timeout 30 -o $inst "https://npmmirror.com/mirrors/python/3.11.9/python-3.11.9-amd64.exe"
  if($LASTEXITCODE -ne 0 -or -not(Test-Path $inst) -or (Get-Item $inst).Length -lt 10000000){throw "Python 安装包下载失败"}
  Say "  安装包 $([math]::Round((Get-Item $inst).Length/1MB,1))MB，静默安装中 ..."
  Start-Process -FilePath $inst -ArgumentList "/quiet","InstallAllUsers=1","PrependPath=1","Include_pip=1" -Wait
  $pyexe="C:/Program Files/Python311/python.exe"
  if(-not(Test-Path $pyexe)){throw "Python 安装后找不到 $pyexe"}
  Say "  Python 安装完成"
}
Say "  使用: $pyexe"
$pyw=Join-Path (Split-Path $pyexe) "pythonw.exe"; if(-not(Test-Path $pyw)){$pyw=$pyexe}

# ---- 2. 下载分卷 ----
Say "[2/6] 从 jsDelivr 下载 10 个分卷 ..."
New-Item -ItemType Directory -Force -Path $dir | Out-Null
if(Test-Path $zip){Remove-Item $zip -Force}
$fs=New-Object System.IO.FileStream($zip,[System.IO.FileMode]::Create)
for($i=0;$i -lt 10;$i++){
  $name="p{0:D2}.bin" -f $i
  $tmp=Join-Path $env:TEMP $name
  $ok=$false
  for($try=1;$try -le 3 -and -not $ok;$try++){
    try{
      & curl.exe -s -L --retry 2 --connect-timeout 20 -o $tmp "$base/$name"
      $len=0; if(Test-Path $tmp){$len=(Get-Item $tmp).Length}
      if($LASTEXITCODE -eq 0 -and $len -gt 0){$ok=$true}
    }catch{}
    if(-not $ok){Say "  $name 第 $try 次失败，重试";Start-Sleep 3}
  }
  if(-not $ok){$fs.Close();throw "下载 $name 失败"}
  $b=[System.IO.File]::ReadAllBytes($tmp)
  $fs.Write($b,0,$b.Length)
  Remove-Item $tmp -Force
  Say ("  {0} {1:N1}MB" -f $name,($b.Length/1MB))
}
$fs.Close()

# ---- 3. 校验 ----
Say "[3/6] 校验 SHA256 ..."
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){throw "SHA256 不匹配: got=$hash"}
Say "  校验通过"

# ---- 4. 解压 + 依赖 ----
Say "[4/6] 解压 + 装依赖 ..."
if(Test-Path "$dir\app"){Remove-Item -Recurse -Force "$dir\app"}
Expand-Archive -Path $zip -DestinationPath $dir -Force
Remove-Item $zip -Force
$app=Join-Path $dir "app"
if(-not(Test-Path "$app\music_server.py")){throw "解压后找不到 app\music_server.py"}
Push-Location $app
& $pyexe -m pip install --disable-pip-version-check -r requirements.txt 2>&1 | Out-Null
if($LASTEXITCODE -ne 0){Say "  pip 返回 $LASTEXITCODE，继续"}
Pop-Location
Say "  依赖就绪"

# ---- 5. 防火墙 + 自启 ----
Say "[5/6] 防火墙 + 开机自启 ..."
try{
  if(-not(Get-NetFirewallRule -DisplayName "MusicServer2233" -ErrorAction SilentlyContinue)){
    New-NetFirewallRule -DisplayName "MusicServer2233" -Direction Inbound -Protocol TCP -LocalPort 2233 -Action Allow -Profile Any | Out-Null
  }
  Say "  防火墙已放行 2233"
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
  Say "  计划任务已建"
}catch{Say "  计划任务失败: $($_.Exception.Message)"}

# ---- 6. 启动 + 自检 ----
Say "[6/6] 启动 + 自检 ..."
Get-Process -Name python,pythonw -ErrorAction SilentlyContinue |
  Where-Object {$_.Path -and $_.Path.StartsWith($dir,[StringComparison]::OrdinalIgnoreCase)} |
  Stop-Process -Force -ErrorAction SilentlyContinue
Start-Process -FilePath "cmd.exe" -ArgumentList "/c","`"$run`"" -WindowStyle Hidden
$ping=$null
for($i=0;$i -lt 20;$i++){
  try{$ping=Invoke-RestMethod -Uri "http://127.0.0.1:2233/ping" -TimeoutSec 3;break}catch{Start-Sleep 3}
}
if(-not $ping){throw "服务没起来，看 $app\server.log"}
Say "  /ping OK"
try{
  $hot=Invoke-RestMethod -Uri "http://127.0.0.1:2233/hot" -TimeoutSec 30
  $n=0; if($hot.songs){$n=$hot.songs.Count}elseif($hot -is [array]){$n=$hot.Count}
  Say "  /hot 歌曲数=$n"
}catch{Say "  /hot 异常: $($_.Exception.Message)"}
Say "=== DONE ==="
