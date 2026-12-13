$fb='D:\s\platform-tools\fastboot.exe'
$adb='D:\s\platform-tools\adb.exe'

python -c "
d=bytearray(open(r'build\thyme-menu.img','rb').read())
c=d[64:576].split(b'\x00')[0]
print('old cmdline:',c)
n=c+b' panic=5'
d[64:576]=n+b'\x00'*(512-len(n))
open(r'build\menu-panic.img','wb').write(bytes(d))
print('new:',n)
"

if(((& $fb devices) -join ' ') -notlike '*fastboot*'){
  & $adb -s 461c1f3f reboot bootloader 2>&1 | Out-Null
  for($i=0;$i -lt 40;$i++){ Start-Sleep -Milliseconds 500; if(((& $fb devices) -join ' ') -like '*fastboot*'){break} }
}
& $fb boot build\menu-panic.img 2>&1 | Out-String | Write-Output
$sw=[Diagnostics.Stopwatch]::StartNew()
$gone=-1; $pgone=-1
while($sw.Elapsed.TotalSeconds -lt 130){
  Start-Sleep -Milliseconds 400
  $fbOn = ((& $fb devices) -join ' ') -like '*fastboot*'
  if($gone -lt 0){
    if(-not $fbOn){ $gone=$sw.Elapsed.TotalSeconds; "gone at $([math]::Round($gone,1))s" }
    continue
  }
  if(((& $adb devices) -join ' ') -like '*461c1f3f*device*'){
    "RESULT ANDROID at $([math]::Round($sw.Elapsed.TotalSeconds,1))s (gone=$([math]::Round($gone,1))s)"
    break
  }
}