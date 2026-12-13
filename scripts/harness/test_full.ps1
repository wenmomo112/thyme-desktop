$fb='D:\s\platform-tools\fastboot.exe'
$adb='D:\s\platform-tools\adb.exe'
if(((& $fb devices) -join ' ') -notlike '*fastboot*'){
  & $adb -s 461c1f3f reboot bootloader 2>&1 | Out-Null
  for($i=0;$i -lt 40;$i++){ Start-Sleep -Milliseconds 500; if(((& $fb devices) -join ' ') -like '*fastboot*'){break} }
}
& $fb flash vendor_boot build\vendor_boot-custom.img 2>&1 | Select-String "OKAY|FAILED" | Out-String
& $fb flash boot build\boot-cpio.img 2>&1 | Select-String "OKAY|FAILED" | Out-String
& $fb --disable-verity --disable-verification flash vbmeta images\vbmeta.img 2>&1 | Select-String "OKAY|FAILED" | Out-String
& $fb --disable-verity --disable-verification flash vbmeta_system images\vbmeta_system.img 2>&1 | Select-String "OKAY|FAILED" | Out-String
$ports0=[System.IO.Ports.SerialPort]::GetPortNames()
& $fb reboot 2>&1 | Out-Null
$sw=[Diagnostics.Stopwatch]::StartNew()
$gone=-1
while($sw.Elapsed.TotalSeconds -lt 150){
  Start-Sleep -Milliseconds 500
  $pn=[System.IO.Ports.SerialPort]::GetPortNames()
  if($pn -ne ($ports0 -join ',')){ "PORTS=[$($pn -join ',')] at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  $g=Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like '*VID_1D6B&PID_0104*' }
  if($g){ "GADGET at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if(((& $adb devices) -join ' ') -like '*461c1f3f*device*'){ "ANDROID at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if(((& $fb devices) -join ' ') -like '*fastboot*'){ "FASTBOOT at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
}
"END $([math]::Round($sw.Elapsed.TotalSeconds,1))s"