param(
  [string]$port = 'COM5',
  [int]$sec = 8,
  [string]$pre = '',      # 十六进制控制序列，如 '03' 表示 Ctrl-C，可多字节 '03 04'
  [string]$cmd = 'echo PROBE_OK_1234'
)
$ErrorActionPreference = 'Stop'
$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 400
$p.Open()
Start-Sleep -Milliseconds 300
[void]$p.ReadExisting()

$sb = New-Object System.Text.StringBuilder
function Drain {
  param([int]$ms)
  $end = (Get-Date).AddMilliseconds($ms)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 60
    try { if ($p.BytesToRead -gt 0) { [void]$sb.Append($p.ReadExisting()) } } catch {}
  }
}

if ($pre) {
  $bytes = $pre -split '[ ,]+' | Where-Object { $_ } | ForEach-Object { [byte][Convert]::ToInt32($_,16) }
  $p.Write([byte[]]$bytes, 0, $bytes.Count)
  Drain 700
}
Drain 700
$p.Write("`r")
Drain 700
$p.Write("$cmd`r")
Drain ($sec*1000)
$p.Close()
"BYTES=$($sb.Length)"
($sb.ToString() -replace "`r","")
