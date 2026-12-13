$fb='D:\s\platform-tools\fastboot.exe'
$adb='D:\s\platform-tools\adb.exe'

# 用官方已签名 boot.img，只改 header 里一个字符，破坏 vbmeta digest
python -c "
d=bytearray(open(r'images\boot.img','rb').read())
print('cmdline before:',d[44:60])
d[44]=0x41  # 'A'
open(r'build\boot-sigtest.img','wb').write(bytes(d))
print('ok',len(d))
"

& $fb boot build\boot-sigtest.img 2>&1 | Out-String | Write-Output
$sw=[Diagnostics.Stopwatch]::StartNew()
$gone=-1; $result='HANG'
while($sw.Elapsed.TotalSeconds -lt 120){
  Start-Sleep -Milliseconds 500
  $fbOn = ((& $fb devices) -join ' ') -like '*fastboot*'
  if($gone -lt 0){ if(-not $fbOn){ $gone=$sw.Elapsed.TotalSeconds; "gone at $([math]::Round($gone,1))s" }; continue }
  if(((& $adb devices) -join ' ') -like '*461c1f3f*device*'){ $result="ANDROID@$([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if($fbOn){ $result="FASTBOOT_BACK@$([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
}
"RESULT gone=$([math]::Round($gone,1))s $result"