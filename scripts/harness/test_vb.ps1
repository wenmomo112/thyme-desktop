$fb='D:\s\platform-tools\fastboot.exe'
$adb='D:\s\platform-tools\adb.exe'
$ports0=[System.IO.Ports.SerialPort]::GetPortNames()
if(((& $fb devices) -join ' ') -notlike '*fastboot*'){
  & $adb -s 461c1f3f reboot bootloader 2>&1 | Out-Null
  for($i=0;$i -lt 40;$i++){ Start-Sleep -Milliseconds 500; if(((& $fb devices) -join ' ') -like '*fastboot*'){break} }
}
"fb: " + ((& $fb devices) -join ' ')
& $fb flash vendor_boot build\vendor_boot-custom.img 2>&1 | Out-String
& $fb boot build\boot-cpio.img 2>&1 | Out-String
$sw=[Diagnostics.Stopwatch]::StartNew()
$gone=-1; $found=''
while($sw.Elapsed.TotalSeconds -lt 120){
  Start-Sleep -Milliseconds 400
  $fbOn=((& $fb devices) -join ' ') -like '*fastboot*'
  if($gone -lt 0){ if(-not $fbOn){ $gone=$sw.Elapsed.TotalSeconds; "gone at $([math]::Round($gone,1))s" }; continue }
  $pn=[System.IO.Ports.SerialPort]::GetPortNames()
  $diff=$pn | Where-Object { $ports0 -notcontains $_ }
  if($diff){ $found=($diff -join ','); "NEWPORT=$found at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  $g=Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like '*VID_1D6B&PID_0104*' }
  if($g){ "GADGET at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if(((& $adb devices) -join ' ') -like '*461c1f3f*device*'){ "ANDROID at $([math]::Round($sw.Elapsed.TotalSeconds,1))s gone=$([math]::Round($gone,1))"; break }
  if($fbOn){ "FASTBOOT_BACK at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
}
"END gone=$([math]::Round($gone,1))"
$pn=[System.IO.Ports.SerialPort]::GetPortNames() -join ','
"ports_after=$pn"