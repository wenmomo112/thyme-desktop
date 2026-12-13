$fb='D:\s\platform-tools\fastboot.exe'
$adb='D:\s\platform-tools\adb.exe'

$ports0 = [System.IO.Ports.SerialPort]::GetPortNames()
"ports_before=" + ($ports0 -join ',')
if(((& $fb devices) -join ' ') -notlike '*fastboot*'){
  & $adb -s 461c1f3f reboot bootloader 2>&1 | Out-Null
  for($i=0;$i -lt 40;$i++){ Start-Sleep -Milliseconds 500; if(((& $fb devices) -join ' ') -like '*fastboot*'){break} }
}
"fastboot state: " + ((& $fb devices) -join ' ')
& $fb boot build\boot-ofw-dbg.img 2>&1 | Out-String | Write-Output
$sw=[Diagnostics.Stopwatch]::StartNew()
$gone=-1; $found=''
while($sw.Elapsed.TotalSeconds -lt 110){
  Start-Sleep -Milliseconds 400
  $fbOn = ((& $fb devices) -join ' ') -like '*fastboot*'
  if($gone -lt 0){ if(-not $fbOn){ $gone=$sw.Elapsed.TotalSeconds; "gone at $([math]::Round($gone,1))s" }; continue }
  $pn=[System.IO.Ports.SerialPort]::GetPortNames()
  $diff = $pn | Where-Object { $ports0 -notcontains $_ }
  if($diff){ $found=($diff -join ','); "NEWPORT=$found at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if(((& $adb devices) -join ' ') -like '*461c1f3f*device*'){ "ANDROID_BACK at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
  if($fbOn){ "FASTBOOT_BACK at $([math]::Round($sw.Elapsed.TotalSeconds,1))s"; break }
}
if($found){
  Start-Sleep 3
  try{
    $p=New-Object System.IO.Ports.SerialPort $found,115200,None,8,one
    $p.ReadTimeout=1500; $p.NewLine="`n"; $p.Open()
    Start-Sleep -Milliseconds 800
    $p.Write("`n")
    Start-Sleep -Milliseconds 800
    $a=$p.ReadExisting()
    $p.Write("uname -a; cat /proc/cmdline; ls /sys/class/udc`n")
    Start-Sleep 2
    $b=$p.ReadExisting()
    "-----SERIAL-----"
    $a
    "-----RESP-----"
    $b
    $p.Close()
  }catch{ "SERIAL_ERR " + $_.Exception.Message }
}