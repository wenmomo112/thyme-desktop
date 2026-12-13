param(
  [string]$port = 'COM5',
  [string[]]$files,
  [string]$remoteDir = '/usr/local/bin',
  [int]$chunk = 2000
)
$ErrorActionPreference = 'Stop'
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
function WaitTx([int]$low = 800) { while ($p.BytesToWrite -gt $low) { Start-Sleep -Milliseconds 5 } }
function Send([string]$s) { $p.Write($s); WaitTx }

Send "stty -echo`r"
Send "mkdir -p $remoteDir`r"
$total = 0
$sw = [Diagnostics.Stopwatch]::StartNew()
foreach ($path in $files) {
  $fi = Get-Item -LiteralPath $path
  $remote = "$remoteDir/$($fi.Name)"
  $bytes = [IO.File]::ReadAllBytes($fi.FullName)
  $b64 = [Convert]::ToBase64String($bytes)
  Send (": > $remote.b64`r")
  for ($i = 0; $i -lt $b64.Length; $i += $chunk) {
    $len = [Math]::Min($chunk, $b64.Length - $i)
    Send ("printf '%s\n' " + $b64.Substring($i,$len) + " >> $remote.b64`r")
  }
  Send ("base64 -d $remote.b64 > $remote; rm -f $remote.b64; chmod +x $remote 2>/dev/null; echo FMARK=`$(stat -c %s $remote)`r")
  $total += $bytes.Length
  "{0,-28} sent={1} local={2} t={3}s" -f $fi.Name, $bytes.Length, $bytes.Length, [int]$sw.Elapsed.TotalSeconds
}
Send "stty echo`r"
$flag.Value = $true
Start-Sleep -Milliseconds 200
try { $th.Stop() } catch {}
[void]$p.ReadExisting()
$p.Write("ls -l $remoteDir | awk '{print `$5, `$9}'`r")
Start-Sleep -Seconds 2
$p.ReadExisting()
$p.Close()
$sw.Stop()
"TOTAL $([math]::Round($total/1MB,2)) MB in $([int]$sw.Elapsed.TotalSeconds)s"
