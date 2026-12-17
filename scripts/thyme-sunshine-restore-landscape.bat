@echo off
chcp 65001 >nul
C:\Windows\System32\OpenSSH\ssh.exe -i "%~dp0thyme_key" -o UserKnownHostsFile="%~dp0known_hosts" -o StrictHostKeyChecking=no -o BatchMode=yes root@192.168.1.91 "/bin/sh /usr/local/bin/thyme-sunshine-orient out"
pause