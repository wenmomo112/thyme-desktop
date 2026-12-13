param(
  [string]$dir = 'C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline\build\debs',
  [string]$port = 'COM5',
  [int]$chunk = 2000
)
$ErrorActionPreference = 'Stop'
$files = Get-ChildItem -LiteralPath $dir -Filter *.deb | Sort-Object Length

$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 500
$p.WriteTimeout = 500
$p.Open()
Start-Sleep -Milliseconds 800
[void]$p.ReadExisting()

$flag = [hashtable]::Synchronized(@{ Value = $false })
$th = [PowerShell]::Create()
[void]$th.AddScript({
  param($sp, $flag)
  while (-not $flag.Value) {
    try { if ($sp.BytesToRead -gt 0) { [void]$sp.ReadExisting() } else { Start-Sleep -Milliseconds 3 } } catch { break }
  }
}).AddArgument($p).AddArgument($flag)
$h = $th.BeginInvoke()

function WaitTx([int]$low = 800) {
  while ($p.BytesToWrite -gt $low) { Start-Sleep -Milliseconds 5 }
}
function Send([string]$s) {
  $p.Write($s)
  WaitTx
}

Send "stty -echo`r"
Send "mkdir -p /tmp/pkgs`r"

$total = 0
$sw = [Diagnostics.Stopwatch]::StartNew()
foreach ($f in $files) {
  $remote = '/tmp/pkgs/' + ($f.Name -replace '%3a','_')
  $bytes = [IO.File]::ReadAllBytes($f.FullName)
  $b64 = [Convert]::ToBase64String($bytes)
  Send (": > $remote.b64`r")
  for ($i = 0; $i -lt $b64.Length; $i += $chunk) {
    $len = [Math]::Min($chunk, $b64.Length - $i)
    Send ("printf '%s\n' " + $b64.Substring($i,$len) + " >> $remote.b64`r")
  }
  Send ("base64 -d $remote.b64 > $remote; sync; rm -f $remote.b64; echo FMARK=`$(stat -c %s $remote)`r")
  $total += $bytes.Length
  "{0,-46} {1,9} B  total={2}KB  t={3}s" -f $f.Name, $bytes.Length, [math]::Round($total/1KB,0), [int]$sw.Elapsed.TotalSeconds
}
Send "stty echo`r"
$flag.Value = $true
Start-Sleep -Milliseconds 200
try { $th.Stop() } catch {}
[void]$p.ReadExisting()
$p.Write("ls -l /tmp/pkgs | awk '{print `$5, `$9}'`r")
Start-Sleep -Seconds 2
$check = $p.ReadExisting()
$p.Close()
$sw.Stop()
""
$check -split "`r?`n" | Where-Object { $_ -match '\.deb' }
"TOTAL $([math]::Round($total/1MB,2)) MB in $([int]$sw.Elapsed.TotalSeconds)s = $([math]::Round($total/1KB/[Math]::Max($sw.Elapsed.TotalSeconds,1),1)) KB/s"
