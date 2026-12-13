param(
  [string]$Root = 'C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline',
  [string]$Script,
  [string]$Cmd,
  [string]$TargetHost = '192.168.1.91'
)
$ssh  = 'C:\Windows\System32\OpenSSH\ssh.exe'
$opt  = @('-i', (Join-Path $Root 'build\thyme_key'), '-o', ("UserKnownHostsFile=" + (Join-Path $Root 'build\known_hosts')), '-o', 'StrictHostKeyChecking=no', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=8')
$target = "root@$TargetHost"

if ($Script) {
  $txt = Get-Content -LiteralPath $Script -Raw -Encoding UTF8
  $txt = $txt.TrimStart([char]0xFEFF) -replace "`r`n", "`n"
  $txt | & $ssh @opt $target 'cat > /tmp/_rsh.sh'
  & $ssh @opt $target 'wc -c /tmp/_rsh.sh; sh /tmp/_rsh.sh' 2>&1 | Out-String
}
elseif ($Cmd) {
  & $ssh @opt $target $Cmd 2>&1 | Out-String
}

