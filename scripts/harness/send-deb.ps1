param(
  [Parameter(Mandatory=$true)][string]$file,
  [Parameter(Mandatory=$true)][string]$remote,
  [string]$port = 'COM5',
  [int]$chunkChars = 1200,
  [int]$burstLines = 24
)
$ErrorActionPreference = 'Stop'
$bytes = [IO.File]::ReadAllBytes($file)
$b64 = [Convert]::ToBase64String($bytes)
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add(": > $remote.b64")
for ($i = 0; $i -lt $b64.Length; $i += $chunkChars) {
  $len = [Math]::Min($chunkChars, $b64.Length - $i)
  $piece = $b64.Substring($i, $len)
  $lines.Add("printf '%s\n' $piece >> $remote.b64")
}
$lines.Add("base64 -d $remote.b64 > $remote")
$lines.Add("rm -f $remote.b64")
$lines.Add("echo ZDONE_FILESIZE=`$(stat -c %s $remote)")

$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 2000
$p.WriteTimeout = 3000
$p.Open()
Start-Sleep -Milliseconds 700
$p.DiscardInBuffer()
$sw = [Diagnostics.Stopwatch]::StartNew()
$buf = New-Object System.Text.StringBuilder
for ($i = 0; $i -lt $lines.Count; $i++) {
  [void]$buf.Append($lines[$i]).Append("`r")
  if (((($i + 1) % $burstLines) -eq 0) -or ($i -eq $lines.Count - 1)) {
    $p.Write($buf.ToString())
    $buf.Clear() | Out-Null
    Start-Sleep -Milliseconds 12
  }
}
$deadline = (Get-Date).AddSeconds(30)
$out = New-Object System.Text.StringBuilder
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Milliseconds 300
  $s = $p.ReadExisting()
  if ($s) { [void]$out.Append($s) }
  if ($out.ToString() -match 'ZDONE_FILESIZE') { Start-Sleep -Milliseconds 1500; [void]$out.Append($p.ReadExisting()); break }
}
$p.Close()
$sw.Stop()
"sent $($bytes.Length) bytes in $([int]$sw.Elapsed.TotalSeconds)s ($([math]::Round($bytes.Length/1KB/[Math]::Max($sw.Elapsed.TotalSeconds,0.1),1)) KB/s)"
$out.ToString() -split "`r?`n" | Where-Object { $_ -match 'ZDONE_FILESIZE|error|denied|No such|Syntax' } | Select-Object -Last 6
