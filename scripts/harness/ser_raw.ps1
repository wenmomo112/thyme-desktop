param([string]$port='COM5',[int]$sec=6)
$ErrorActionPreference='Stop'
$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout=500
$p.Open()
Start-Sleep -Milliseconds 300
[void]$p.ReadExisting()
$sb = New-Object System.Text.StringBuilder
for($i=0;$i -lt 4;$i++){ $p.Write("`r"); Start-Sleep -Milliseconds 500 }
$deadline=(Get-Date).AddSeconds($sec)
while((Get-Date) -lt $deadline){
  Start-Sleep -Milliseconds 150
  try { if($p.BytesToRead -gt 0){ [void]$sb.Append($p.ReadExisting()) } } catch {}
}
$p.Close()
"BYTES=$($sb.Length)"
$sb.ToString() -replace "`r",""
