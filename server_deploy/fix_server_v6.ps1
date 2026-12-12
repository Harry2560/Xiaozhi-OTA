<#
  Public music server hotfix (code update + bad cache cleanup + restart).
  ASCII-only to avoid PowerShell 5.1 GBK/UTF-8 parse errors.
#>
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$base  = "https://harry2560.github.io/Xiaozhi-OTA/server_deploy"
$dir   = "C:\xiaozhi_music"
$app   = Join-Path $dir "app"
$cache = Join-Path $app "cache128rail4"
$zip   = Join-Path $env:TEMP "slim_fixed.zip"
$want  = "028f2c89e43c4b2a0309aeab32ba83ad5a6ff3397ff6ad4bf4771e2d3dcc8690"
$log   = "C:\xiaozhi_music\fix_log.txt"
function Say($m){ $line="[$(Get-Date -Format HH:mm:ss)] $m"; Write-Host $line; Add-Content -Path $log -Value $line }
Set-Content -Path $log -Value "=== fix_server_v6 start ==="

Say "[1/6] Download new code package..."
for($i=1;$i -le 8;$i++){
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  & curl.exe -s -L --connect-timeout 15 --max-time 60 -o $zip "$base/slim_fixed_v5.zip`?t=$i$(Get-Random)"
  $len=0; if(Test-Path $zip){$len=(Get-Item $zip).Length}
  if($len -gt 50000){ Say "  downloaded $len bytes"; break }
  Say "  attempt $i failed, retry"; Start-Sleep 2
}
if(-not(Test-Path $zip) -or (Get-Item $zip).Length -lt 50000){ throw "download failed" }
$hash=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if($hash -ne $want){ throw "SHA256 mismatch: $hash" }
Say "  checksum OK"

Say "[2/6] Stop services..."
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'music_server\.py|watchdog\.py' } | ForEach-Object {
  Say "  stop pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep 2

Say "[3/6] Extract to temp..."
$tmp = Join-Path $env:TEMP "slim_fixed_ex"
if(Test-Path $tmp){ Remove-Item -Recurse -Force $tmp }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$srcApp = Join-Path $tmp "app"

Say "[4/6] Overwrite code files (keep cache dir)..."
$overwrite = @("music_server.py","netease_login.py","watchdog.py","autostart.py","public_tunnel.py","detach_child.py","mid_layer.py","requirements.txt","_all_stations.json")
foreach($f in $overwrite){
  $s=Join-Path $srcApp $f; $d=Join-Path $app $f
  if(Test-Path $s){ Copy-Item -Force $s $d; Say "  updated $f" }
}

Say "[5/6] Clean bad cache..."
if(Test-Path $cache){
  $bad = @("ne_3356938736","ne_3443412579","ne_3400751476","ne_3385543623","ne_259138","8a5c014e370a51b5")
  foreach($id in $bad){
    foreach($ext in @(".mp3",".meta",".lrc")){
      $p=Join-Path $cache "$id$ext"
      if(Test-Path $p){ Remove-Item -Force $p; Say "  del $id$ext" }
    }
  }
  $n=0
  Get-ChildItem -Path $cache -Filter "*.mp3" | ForEach-Object {
    if($_.Length -lt 600000){
      $b=$_.BaseName
      Remove-Item -Force $_.FullName -ErrorAction SilentlyContinue
      foreach($ext in @(".meta",".lrc")){ Remove-Item -Force (Join-Path $cache "$b$ext") -ErrorAction SilentlyContinue }
      $n++
    }
  }
  Say "  removed $n short preview clips"
}

Say "[6/6] Restart services..."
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
Say "=== fix_server_v6 done ==="
