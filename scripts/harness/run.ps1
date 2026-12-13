param(
  [Parameter(Mandatory=$true)][string]$cmd,
  [int]$wait = 12,
  [string]$port = 'COM5'
)
# 稳健串口执行器（thyme 主线 /dev/ttyGS0 上的 root bash）：
#  - 结束标记用 echo ZDONE''MARK ：tty 回显的是带引号的原文，只有真正的输出才是 ZDONEMARK，
#    避免"回显即命中"导致的假完成。
#  - 剥掉 readline 的括号粘贴转义 (ESC[?2004h/l) 与其它 CSI 序列。
$ErrorActionPreference = 'Stop'
$ESC = [string][char]27
$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 400
$p.WriteTimeout = 20000
$p.Open()
Start-Sleep -Milliseconds 250
[void]$p.ReadExisting()

$sb = New-Object System.Text.StringBuilder
function Drain([int]$ms) {
  $end = (Get-Date).AddMilliseconds($ms)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 50
    try { if ($p.BytesToRead -gt 0) { [void]$sb.Append($p.ReadExisting()) } } catch {}
  }
}
function Clean([string]$s) {
  $s = $s -replace ($ESC + '\[[0-9;?]*[a-zA-Z]'), ''
  $s = $s -replace ($ESC + '\][^\a]*\a'), ''
  $s = $s -replace ($ESC + '\(B'), ''
  return ($s -replace "`r", "")
}

# 清掉可能卡住的前台读、关掉括号粘贴与回显
$p.Write("q`r"); Drain 350
$p.Write([string][char]0x03); Drain 300
$p.Write("bind 'set enable-bracketed-paste off' 2>/dev/null; stty -echo 2>/dev/null`r"); Drain 500
[void]$sb.Clear()

$p.Write("$cmd; echo ZDONE''MARK`r")
$deadline = (Get-Date).AddSeconds($wait)
$hit = $false
while ((Get-Date) -lt $deadline) {
  Drain 250
  if ((Clean $sb.ToString()) -match 'ZDONEMARK') { $hit = $true; break }
}
Drain 400
$p.Write("stty echo 2>/dev/null`r"); Drain 150
$p.Close()
$out = Clean $sb.ToString()
$out = $out -replace 'ZDONEMARK', ''
if (-not $hit) { $out += "`n<<TIMEOUT ${wait}s>>" }
$out.Trim()
