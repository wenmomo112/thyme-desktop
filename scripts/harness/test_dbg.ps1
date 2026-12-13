$fb='D:\s\platform-tools\fastboot.exe'
$adb='D:\s\platform-tools\adb.exe'
& $adb -s 461c1f3f reboot bootloader 2>&1 | Out-Null
$ok=$false
for($i=0;$i -lt 40;$i++){ Start-Sleep -Milliseconds 500; if(((& $fb devices) -join ' ') -like '*fastboot*'){ $ok=$true; break } }
if(-not $ok){ "NO_FASTBOOT"; exit }
"fastboot ready"
& $fb boot build\boot-dbg.img 2>&1 | Out-String | Write-Output
$sw=[Diagnostics.Stopwatch]::StartNew()
$gone=-1; $result='HANG'; $ports0=[System.IO.Ports.SerialPort]::GetPortNames() -join ','
"ports_before=$ports0"
while($sw.Elapsed.TotalSeconds -lt 150){
  Start-Sleep -Milliseconds 400
  $fbOn = ((& $fb devices) -join ' ') -like '*fastboot*'
  if($gone -lt 0){ if(-not $fbOn){ $gone=$sw.Elapsed.TotalSeconds; "gone at $([math]::Round($gone,1))s" }; continue }
  $g = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like '*VID_1D6B&PID_0104*' }
  if($g){ $result="GADGET@$([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  $ports=[System.IO.Ports.SerialPort]::GetPortNames() -join ','
  if($ports -ne $ports0){ $result="PORTS[$ports]@$([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if(((& $adb devices) -join ' ') -like '*461c1f3f*device*'){ $result="ANDROID@$([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if($fbOn){ $result="FASTBOOT_BACK@$([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
}
"RESULT gone=$([math]::Round($gone,1))s $result"
$ports=[System.IO.Ports.SerialPort]::GetPortNames() -join ','
"ports_after=$ports"