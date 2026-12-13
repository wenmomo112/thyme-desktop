#!/bin/sh
set -e
cat > /usr/local/bin/thyme-svc <<'SEOF'
#!/bin/sh
# thyme-svc —— 手机上的关键服务守护（dockerd / 容器 / sshd / wpa_supplicant / 桌面）
LOG=/tmp/thyme-svc.log
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

ensure_dockerd() {
	pgrep -x dockerd >/dev/null 2>&1 && return 0
	log "dockerd 不在，拉起"
	setsid dockerd -H unix:///var/run/docker.sock >>/tmp/dockerd.log 2>&1 </dev/null &
	i=0
	while [ $i -lt 60 ]; do
		i=$((i+1)); sleep 1
		docker info >/dev/null 2>&1 && { log "dockerd 就绪 (${i}s)"; return 0; }
	done
	log "dockerd 启动超时"; return 1
}
ensure_container() {
	state=$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)
	[ "$state" = "true" ] || { log "容器 $1 未运行(state=$state)，docker start"; docker start "$1" >>"$LOG" 2>&1; }
}
ensure_sshd() {
	pgrep -x sshd >/dev/null 2>&1 && return 0
	log "sshd 不在，拉起"; mkdir -p /run/sshd
	[ -f /etc/ssh/ssh_host_ed25519_key ] || ssh-keygen -A >/dev/null 2>&1
	/usr/sbin/sshd 2>>/tmp/sshd.err
}
ensure_wifi() {
	iw dev wlan0 link 2>/dev/null | grep -q "^Connected" && return 0
	log "wlan0 未连接，尝试重连"
	ip link set wlan0 up 2>/dev/null
	pgrep -x wpa_supplicant >/dev/null 2>&1 || \
		wpa_supplicant -B -i wlan0 -D nl80211 -c /etc/wpa_supplicant/wpa.conf -f /tmp/wpa.log 2>/dev/null
	sleep 3
	ip addr replace 192.168.1.91/24 dev wlan0 2>/dev/null
	ip route replace default via 192.168.1.1 dev wlan0 2>/dev/null
	printf 'nameserver 192.168.1.1\nnameserver 8.8.8.8\n' > /etc/resolv.conf
}
ensure_desktop() {
	pgrep -f "Xorg :0" >/dev/null 2>&1 && return 0
	log "X 未运行，拉起桌面"
	[ -x /usr/local/bin/desktop ] && /usr/local/bin/desktop start >>"$LOG" 2>&1
}
once() { ensure_wifi; ensure_sshd; ensure_dockerd && { ensure_container snowluma; ensure_container astrbot; }; ensure_desktop; }
case "$1" in
	once) once ;;
	run) log "守护启动 pid=$$"; while : ; do once; sleep 20; done ;;
	*) echo "用法: thyme-svc once|run" ;;
esac
SEOF
chmod +x /usr/local/bin/thyme-svc
sh -n /usr/local/bin/thyme-svc && echo "svc sh -n ok"

# 容器重启策略固化
docker update --restart=unless-stopped snowluma astrbot

# 追加到开机钩子（第 7 段）
grep -q "thyme-svc" /etc/thyme-boot.sh || cat >> /etc/thyme-boot.sh <<'HEOF'

# 7) Docker 与常驻服务守护（dockerd / 容器 / sshd 掉了自动拉起）
if [ -x /usr/local/bin/thyme-svc ]; then
  pgrep -f "thyme-svc run" >/dev/null 2>&1 || setsid sh /usr/local/bin/thyme-svc run >>/tmp/thyme-svc.log 2>&1 </dev/null &
  sleep 2
fi
HEOF
tail -8 /etc/thyme-boot.sh

echo "== 立刻执行一次 =="
/usr/local/bin/thyme-svc once
echo "== 启动守护 =="
pgrep -f "thyme-svc run" >/dev/null 2>&1 || setsid sh /usr/local/bin/thyme-svc run >>/tmp/thyme-svc.log 2>&1 </dev/null &
sleep 3
pgrep -af "thyme-svc run" | head -2
echo "== 状态 =="
docker ps --format "{{.Names}} {{.Status}}"
iw dev wlan0 link | head -3
pgrep -c sshd
