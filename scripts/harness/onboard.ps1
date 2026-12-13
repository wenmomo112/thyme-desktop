param(
  [string]$port = 'COM5',
  [string]$build = 'C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline\build'
)
$ErrorActionPreference = 'Stop'
$pw = (Get-Content -LiteralPath "$build\root_pw.txt" -Raw).Trim()

$p = New-Object System.IO.Ports.SerialPort $port,115200,'None',8,'One'
$p.ReadTimeout = 400
$p.WriteTimeout = 6000
$p.Open()
Start-Sleep -Milliseconds 300
[void]$p.ReadExisting()

$flag = [hashtable]::Synchronized(@{ Value = $false })
$acc  = [System.Text.StringBuilder]::new()
$th = [PowerShell]::Create()
[void]$th.AddScript({
  param($sp, $flag, $sb)
  while (-not $flag.Value) {
    try {
      if ($sp.BytesToRead -gt 0) {
        $s = $sp.ReadExisting()
        [void]$sb.Append($s)
      } else { Start-Sleep -Milliseconds 3 }
    } catch { break }
  }
}).AddArgument($p).AddArgument($flag).AddArgument($acc)
$h = $th.BeginInvoke()

function Send([string]$s) {
  $p.Write($s)
  $bw = 0
  while ($p.BytesToWrite -gt 500) { Start-Sleep -Milliseconds 5; $bw++ ; if($bw -gt 2000){break} }
}
function Mark { [void]$acc.Clear() }
function WaitFor([string]$pat, [int]$sec = 10) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.Elapsed.TotalSeconds -lt $sec) {
    $t = $acc.ToString()
    if ($t -match $pat) { return $t }
    Start-Sleep -Milliseconds 120
  }
  return $acc.ToString()
}
function Run([string]$cmd, [int]$sec = 10) {
  Mark
  Send "$cmd`r"
  $t = WaitFor 'ZDONE_MARK' $sec
  return ($t -replace "`r","")
}
function PutFile([string]$local, [string]$remote, [int]$chunk = 900) {
  $bytes = [IO.File]::ReadAllBytes($local)
  $b64 = [Convert]::ToBase64String($bytes)
  Mark
  Send ": > $remote.b64`r"
  Start-Sleep -Milliseconds 200
  for ($i = 0; $i -lt $b64.Length; $i += $chunk) {
    $len = [Math]::Min($chunk, $b64.Length - $i)
    Send ("printf '%s' " + $b64.Substring($i,$len) + " >> $remote.b64`r")
  }
  Send "base64 -d $remote.b64 > $remote; rm -f $remote.b64; chmod +x $remote; echo SZ=`$(stat -c %s $remote); echo ZDONE_MARK`r"
  $t = WaitFor 'ZDONE_MARK' 30
  return ("$remote local=$($bytes.Length) " + (($t -split "`r?`n" | Where-Object { $_ -match 'SZ=' }) -join ' '))
}

# 1) 等 shell
Send "`r"
$t = WaitFor 'root@|# ' 25
"prompt: " + (($t -split "`r?`n" | Where-Object { $_ -match 'root@|#' } | Select-Object -Last 1))

# 2) 关回显、建目录
Send "stty -echo`r"; Start-Sleep -Milliseconds 300
Send "mkdir -p /etc/wpa_supplicant /run/sshd /var/log`r"; Start-Sleep -Milliseconds 400
[void]$p.ReadExisting()

# 3) 传文件
PutFile "$build\thyme-boot.sh"          '/etc/thyme-boot.sh'
PutFile "$build\wpa-5g.conf"            '/etc/wpa_supplicant/wpa.conf'
PutFile "$build\wpa-24g.conf"           '/etc/wpa_supplicant/wpa-24g.conf'

# 4) root 密码 + sshd 配置
Run "echo 'root:$pw' | chpasswd && echo PASS_SET" 12
Run "mkdir -p /etc/ssh/sshd_config.d; printf 'PermitRootLogin yes\nPasswordAuthentication yes\nUsePAM no\n' > /etc/ssh/sshd_config.d/99-thyme.conf; ssh-keygen -A >/dev/null 2>&1; echo SSHCFG_OK" 20

# 5) init 里挂启动钩子（仅在首行是 shebang 时插到第 2 行）
Run "head -1 /usr/sbin/init" 8
Run "[ -f /usr/sbin/init.bak ] || cp /usr/sbin/init /usr/sbin/init.bak; L1=`$(head -1 /usr/sbin/init); if [ `"`$L1`" = '#!/bin/sh' ]; then grep -q thyme-boot /usr/sbin/init || sed -i '1a sh -c `"/etc/thyme-boot.sh &`"' /usr/sbin/init; fi; sh -n /usr/sbin/init && echo INIT_SYNTAX_OK; head -3 /usr/sbin/init" 15

# 6) 立即跑一遍钩子
Run "sh -c '/etc/thyme-boot.sh'; tail -6 /tmp/thyme-boot.log" 60

Send "stty echo`r"
$flag.Value = $true
Start-Sleep -Milliseconds 300
try { $th.Stop() } catch {}
[void]$p.ReadExisting()
$p.Close()

# 7) 从 Windows 侧验证
Start-Sleep -Seconds 3
$ping = Test-Connection -TargetName '192.168.1.91' -Count 2 -Quiet -ErrorAction SilentlyContinue
"ping 192.168.1.91 = $ping"
$tc = Test-NetConnection -ComputerName '192.168.1.91' -Port 22 -WarningAction SilentlyContinue
"tcp22 = $($tc.TcpTestSucceeded)"
