<#
  公网音乐服务器增量修复（不动自启/防火墙，只更新代码+清错缓存+重启）
  用法：云助手 PowerShell 执行
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$base  = "https://raw.githubusercontent.com/Harry2560/Xiaozhi-OTA/main/server_deploy"
$dir   = "C:\xiaozhi_music"
$app   = Join-Path $dir "app"
$cache = Join-Path $app "cache128rail4"
$zip   = Join-Path $env:TEMP "slim_fixed.zip"
$want  = "430ec126f7cb2141ebc21eb4f57d219ef818a461ae2a355e401ac94ad9fb303f"
$log   = "C:\xiaozhi_music\fix_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_server start ==="

Say "[1/6] 下载新代码包..."
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --connect-timeout 15 --max-time 60 -o $zip "$base/slim_fixed.zip`?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 50000){ Say "  下载 $len 字节"; break }
  Say "  第 $i 次失败，重试"; Start-Sleep 2
}
if(-not(Test-Path $zip) -or (Get-Item $zip).Length -lt 50000){ throw "下载失败" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 不匹配: $hash" }
Say "  校验通过"

Say "[2/6] 停服务..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[3/6] 解压到临时目录..."
$tmp = Join-Path $env:TEMP "slim_fixed_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$srcApp = Join-Path $tmp "app"

Say "[4/6] 覆盖代码文件（保留缓存目录）..."
$overwrite = @("music_server.py","netease_login.py","watchdog.py","autostart.py","public_tunnel.py","detach_child.py","mid_layer.py","requirements.txt","_all_stations.json")
foreach($f in $overwrite){
  $s=Join-Path $srcApp $f; $d=Join-Path $app $f
  if(Test-Path $s){ Copy-Item -Force $s $d; Say "  updated $f" }
}
# cookie 不覆盖（服务器上的可能是更新的登录态）

Say "[5/6] 清理错误缓存..."
if(Test-Path $cache){
  $bad = @("ne_3356938736","ne_3443412579","ne_3400751476","ne_3385543623","ne_259138","8a5c014e370a51b5")
  foreach($id in $bad){
    foreach($ext in @(".mp3",".meta",".lrc")){
      $p=Join-Path $cache "$id$ext"
      if(Test-Path $p){ Remove-Item -Force $p; Say "  del $id$ext" }
    }
  }
  # 删所有 30s 试听片段（<600KB 的 mp3 及其 meta/lrc）
  $n=0
  Get-ChildItem -Path $cache -Filter "*.mp3" | ForEach-Object {
    if($_.Length -lt 600000){
      $b=$_.BaseName
      Remove-Item -Force $_.FullName -ErrorAction SilentlyContinue
      foreach($ext in @(".meta",".lrc")){ Remove-Item -Force (Join-Path $cache "$b$ext") -ErrorAction SilentlyContinue }
      $n++
    }
  }
  Say "  删除 30s 试听片段 $n 个"
}

Say "[6/6] 重启服务..."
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
Say "=== fix_server done ==="
