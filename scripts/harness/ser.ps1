param(
  [Parameter(Mandatory=$true)][string]$cmd,
  [int]$wait = 10,
  [string]$port = 'COM5',
  [switch]$keepEcho
)
# 稳健串口封装：先关掉 tty 回显（否则回显里自带 ZDONEMARK 会让等待提前结束），再发命令。
$ErrorActionPreference = 'Stop'
$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 2000
$p.WriteTimeout = 8000
$p.Open()
Start-Sleep -Milliseconds 400
[void]$p.ReadExisting()
$p.Write("`r")
Start-Sleep -Milliseconds 400
[void]$p.ReadExisting()
$p.Write("stty -echo`r")
Start-Sleep -Milliseconds 400
[void]$p.ReadExisting()

$mark = 'ZDONEMARK'
$p.Write("$cmd; echo $mark`r")
$deadline = (Get-Date).AddSeconds($wait)
$sb = New-Object System.Text.StringBuilder
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Milliseconds 200
  try { $s = $p.ReadExisting() } catch { $s = '' }
  if ($s) { [void]$sb.Append($s) }
  $t = $sb.ToString()
  if ([regex]::Matches($t, [regex]::Escape($mark)).Count -ge 1 -and $t.Length -gt $mark.Length + 8) {
    # 再收一点尾巴
    Start-Sleep -Milliseconds 300
    try { [void]$sb.Append($p.ReadExisting()) } catch {}
    break
  }
}
if (-not $keepEcho) { $p.Write("stty echo`r"); Start-Sleep -Milliseconds 150 }
$p.Close()
($sb.ToString() -replace [regex]::Escape($mark), '') -replace "`r", ""
