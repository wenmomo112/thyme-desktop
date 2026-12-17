$ErrorActionPreference = "Continue"
$root = "C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline"
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"
$opt = @("-i", "$root\build\thyme_key", "-o", "UserKnownHostsFile=$root\build\known_hosts", "-o", "StrictHostKeyChecking=no", "-o", "BatchMode=yes", "-o", "ConnectTimeout=6")
$ml = "$root\build\moonlight\Moonlight.exe"
& $ssh @opt root@192.168.1.91 "/bin/sh /usr/local/bin/thyme-sunshine-orient in" | Out-Null
try {
  $p = Start-Process $ml -ArgumentList @(
    "stream","192.168.1.91","Desktop",
    "--resolution","540x1170","--fps","30","--bitrate","10000",
    "--display-mode","windowed","--absolute-mouse",
    "--video-codec","H.264"
  ) -PassThru -Wait
} finally {
  Start-Sleep -Seconds 2
  & $ssh @opt root@192.168.1.91 "/bin/sh /usr/local/bin/thyme-sunshine-orient out" | Out-Null
}