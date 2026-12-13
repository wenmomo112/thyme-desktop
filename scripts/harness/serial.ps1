param(
  [Parameter(Mandatory=$true)][string]$cmd,
  [int]$wait = 8,
  [string]$port = 'COM5'
)
$ErrorActionPreference = 'Stop'
$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 3000
$p.Open()
Start-Sleep -Milliseconds 900
$p.DiscardInBuffer()
$mark = 'ZDONEMARK'
$p.Write("$cmd; echo $mark`r")
$deadline = (Get-Date).AddSeconds($wait)
$sb = New-Object System.Text.StringBuilder
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Milliseconds 250
  $s = $p.ReadExisting()
  if ($s) {
    [void]$sb.Append($s)
    if ($sb.ToString() -match [regex]::Escape($mark)) { break }
  }
}
$p.Close()
$out = $sb.ToString()
$out -replace [regex]::Escape($mark),''
