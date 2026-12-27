#!/usr/bin/env bash
# Boots one Firecracker microVM on a Linux host with KVM.
# Commands follow Firecracker's getting-started guide:
# https://github.com/firecracker-microvm/firecracker/blob/main/docs/getting-started.md
# Three changes for the browser are marked CHANGE. For demos only: production needs the jailer.
#
#   bash fc_boot.sh check    can this host run Firecracker?
#   bash fc_boot.sh files    download the kernel, the Ubuntu disk and Firecracker (once)
#   bash fc_boot.sh fire     terminal 1: start Firecracker, leave it open
#   bash fc_boot.sh start    terminal 2: network, settings, InstanceStart
#   bash fc_boot.sh ssh      terminal 2: open a shell in the microVM
#   bash fc_boot.sh clean    remove the network rules afterwards
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
FC_DIR="${FC_DIR:-/srv/microvm}"
API_SOCKET="${API_SOCKET:-/tmp/firecracker.socket}"
PCI_FLAG="${PCI_FLAG---enable-pci}"     # optional in the guide; run with PCI_FLAG= to leave it out
TAP_DEV="tap0"; TAP_IP="172.16.0.1"; GUEST_IP="172.16.0.2"; MASK_SHORT="/30"
FC_MAC="06:00:AC:10:00:02"
ARCH="$(uname -m)"
HUGE_POOL="${HUGE_POOL:-/proc/sys/vm/nr_hugepages}"; MEMINFO="${MEMINFO:-/proc/meminfo}"

die() { echo "STOP: $*" >&2; exit 1; }
workdir() { [ -d "$FC_DIR" ] || die "$FC_DIR does not exist"; cd "$FC_DIR"; }
newest() { find . -maxdepth 1 -name "$1" | sort -V | tail -1; }

guest() {
  local key; key="$(newest '*.id_rsa')"; [ -n "$key" ] || die "no SSH key, run: files"
  ssh -i "$key" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
      -o LogLevel=ERROR -o ConnectTimeout=2 "$@"
}

put() {
  local code
  code="$(sudo curl -s -o /tmp/fc_reply -w '%{http_code}' -X PUT \
    --unix-socket "$API_SOCKET" --data "$2" "http://localhost$1")" \
    || die "no answer on $API_SOCKET. Is Firecracker running in terminal 1?"
  echo "PUT $1  ->  $code"
  case "$code" in 2*) ;; *) sudo cat /tmp/fc_reply; echo; exit 1 ;; esac
}

check() {
  local t missing=""
  echo "Host:   $(uname -sr) $ARCH"
  for t in curl wget jq ssh ssh-keygen unsquashfs mkfs.ext4 e2fsck ip nft; do
    command -v "$t" >/dev/null || [ -x "/usr/sbin/$t" ] || missing="$missing $t"
  done
  if [ -n "$missing" ]; then echo "Tools:  missing:$missing"; else echo "Tools:  all found"; fi
  if [ ! -e /dev/kvm ]; then echo "KVM:    NOT FOUND"; exit 1; fi
  ls -l /dev/kvm
  if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then echo "KVM:    OK"; else echo "KVM:    FAIL, no access"; exit 1; fi
}

files() {
  workdir
  [ -z "$(newest '*.ext4')" ] || die "files already here. To start again: sudo rm -rf $FC_DIR/*"
  local s3="https://s3.amazonaws.com/spec.ccfc.min" prefix kernel_key ubuntu_key ubuntu_version url latest

  # 1. The kernel, from Firecracker's own CI
  prefix="$(curl -fsSL "$s3?list-type=2&prefix=firecracker-ci/&delimiter=/" \
    | grep -oP '(?<=<Prefix>)firecracker-ci/[0-9]{8}-[^/]+/(?=</Prefix>)' | sort | tail -1)"
  [ -n "$prefix" ] || die "could not list Firecracker's CI files"
  kernel_key="$(curl -fsSL "$s3?list-type=2&prefix=${prefix}${ARCH}/vmlinux-" \
    | grep -oP "(?<=<Key>)(${prefix}${ARCH}/vmlinux-[0-9]+\.[0-9]+\.[0-9]{1,3})(?=</Key>)" | sort -V | tail -1)"
  [ -n "$kernel_key" ] || die "no kernel found for $ARCH"
  wget -nv "$s3/$kernel_key"

  # 2. The Ubuntu root filesystem, with a new SSH key added
  ubuntu_key="$(curl -fsSL "$s3?list-type=2&prefix=${prefix}${ARCH}/ubuntu-" \
    | grep -oP "(?<=<Key>)(${prefix}${ARCH}/ubuntu-[0-9]+\.[0-9]+\.squashfs)(?=</Key>)" | sort -V | tail -1)"
  [ -n "$ubuntu_key" ] || die "no Ubuntu image found for $ARCH"
  ubuntu_version="$(basename "$ubuntu_key" .squashfs | grep -oE '[0-9]+\.[0-9]+')"
  wget -nv -O "ubuntu-$ubuntu_version.squashfs.upstream" "$s3/$ubuntu_key"
  unsquashfs -no-progress "ubuntu-$ubuntu_version.squashfs.upstream" >/dev/null || true
  [ -d squashfs-root/root ] || die "the Ubuntu image did not unpack"
  ssh-keygen -q -f id_rsa -N ""
  mkdir -p squashfs-root/root/.ssh
  cp id_rsa.pub squashfs-root/root/.ssh/authorized_keys
  mv id_rsa "ubuntu-$ubuntu_version.id_rsa"
  sudo chown -R root:root squashfs-root
  truncate -s 8G "ubuntu-$ubuntu_version.ext4"          # CHANGE 1: the guide uses 1G
  sudo mkfs.ext4 -q -d squashfs-root -F "ubuntu-$ubuntu_version.ext4"
  sudo rm -rf squashfs-root
  cp --sparse=always "ubuntu-$ubuntu_version.ext4" rootfs.base    # clean copy for fc_time.sh

  # 3. The latest Firecracker release
  url="https://github.com/firecracker-microvm/firecracker/releases"
  latest="$(basename "$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$url/latest")")"
  curl -fsSL "$url/download/$latest/firecracker-$latest-$ARCH.tgz" | tar -xz
  mv "release-$latest-$ARCH/firecracker-$latest-$ARCH" firecracker

  echo
  echo "Kernel:       $(newest 'vmlinux-*')"
  e2fsck -fn "$(newest '*.ext4')" >/dev/null 2>&1 || die "the disk image is not valid"
  echo "Rootfs:       $(newest '*.ext4')"
  echo "SSH key:      $(newest '*.id_rsa')"
  echo "Firecracker:  $(./firecracker --version | head -1)"
}

fire() {
  workdir
  sudo rm -f "$API_SOCKET"
  # shellcheck disable=SC2086
  exec sudo ./firecracker --api-sock "$API_SOCKET" $PCI_FLAG
}

net_down() {
  sudo ip link del "$TAP_DEV" 2>/dev/null || true
  sudo nft delete table firecracker 2>/dev/null || true
  { sudo nft -a list chain ip filter FORWARD 2>/dev/null || true; } \
    | awk '/comment "firecracker"/ {print $NF}' \
    | xargs -r -n1 sudo nft delete rule ip filter FORWARD handle
}

net_up() {
  local iface
  net_down
  sudo ip tuntap add dev "$TAP_DEV" mode tap
  sudo ip addr add "${TAP_IP}${MASK_SHORT}" dev "$TAP_DEV"
  sudo ip link set dev "$TAP_DEV" up
  echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward >/dev/null
  iface="$(ip -j route list default | jq -r '.[0].dev')"
  if [ -z "$iface" ] || [ "$iface" = null ]; then die "no default network interface"; fi

  sudo nft add table firecracker
  sudo nft "add chain firecracker postrouting { type nat hook postrouting priority srcnat; policy accept; }"
  sudo nft add rule firecracker postrouting ip saddr "$GUEST_IP" oifname "$iface" counter masquerade
  if ! sudo nft list chain ip filter FORWARD >/dev/null 2>&1; then
    sudo nft add table ip filter
    sudo nft "add chain ip filter FORWARD { type filter hook forward priority filter; policy drop; }"
  fi
  sudo nft add rule ip filter FORWARD iifname "$TAP_DEV" oifname "$iface" accept comment \"firecracker\"
  sudo nft add rule ip filter FORWARD iifname "$iface" oifname "$TAP_DEV" accept comment \"firecracker\"
  sudo nft "add chain firecracker forward { type filter hook forward priority filter; policy accept; }"
  sudo nft add rule firecracker forward oifname "$TAP_DEV" ct state established,related accept
  sudo nft add rule firecracker forward oifname "$TAP_DEV" drop
  echo "Network: $TAP_DEV to $iface"
}

# 2048 MiB of guest memory needs 1024 free pages of 2 MiB on the host.
# https://github.com/firecracker-microvm/firecracker/blob/main/docs/hugepages.md
huge_pool() {
  local free
  free="$(awk '/HugePages_Free/ {print $2}' "$MEMINFO")"
  if [ "${free:-0}" -lt 1024 ]; then
    echo 1100 | sudo tee "$HUGE_POOL" >/dev/null
    free="$(awk '/HugePages_Free/ {print $2}' "$MEMINFO")"
  fi
  [ "${free:-0}" -ge 1024 ] || die "only ${free:-0} huge pages free, 1024 needed. Restart the Linux host and try again"
  echo "Huge pages: $free free"
}

configure() {
  workdir
  local kernel rootfs
  kernel="$(newest 'vmlinux-*')"; rootfs="${ROOTFS:-$(newest '*.ext4')}"
  if [ -z "$kernel" ] || [ -z "$rootfs" ]; then die "run first: files"; fi
  net_up
  huge_pool
  # CHANGE 2: 2048 MiB of memory, the guide uses 1024
  # CHANGE 3: 2M huge pages, the guide leaves them off
  put /machine-config '{"vcpu_count": 2, "mem_size_mib": 2048, "huge_pages": "2M"}'
  put /boot-source "{\"kernel_image_path\": \"$kernel\", \"boot_args\": \"console=ttyS0 reboot=k panic=1\"}"
  put /drives/rootfs "{\"drive_id\": \"rootfs\", \"path_on_host\": \"$rootfs\", \"is_root_device\": true, \"is_read_only\": false}"
  put /network-interfaces/net1 "{\"iface_id\": \"net1\", \"guest_mac\": \"$FC_MAC\", \"host_dev_name\": \"$TAP_DEV\"}"
}

go() {
  workdir
  local t0 t1
  t0="$(date +%s%N)"
  put /actions '{"action_type": "InstanceStart"}'
  until timeout 0.3 bash -c "</dev/tcp/$GUEST_IP/22" 2>/dev/null && guest "root@$GUEST_IP" true 2>/dev/null; do
    [ $(( $(date +%s%N) - t0 )) -lt 60000000000 ] || die "no SSH after 60 s. Read terminal 1"
    sleep 0.05
  done
  t1="$(date +%s%N)"
  echo "Start call to SSH: $(( (t1 - t0) / 1000000 )) ms"

  # Internet inside the guest, from the guide
  guest "root@$GUEST_IP" "ip route add default via $TAP_IP dev eth0
    echo 'nameserver 8.8.8.8' > /etc/resolv.conf
    echo 'options single-request-reopen' >> /etc/resolv.conf"
  # Not in the guide: set the guest clock from the host, so HTTPS certificates check out
  guest "root@$GUEST_IP" "date -s @$(date +%s) >/dev/null"
  # Copy the guest script in
  guest "root@$GUEST_IP" "cat > /root/fc_guest.sh" < "$HERE/fc_guest.sh"
}

case "${1:-}" in
  check) check ;;
  files) files ;;
  fire) fire ;;
  start) configure; go ;;
  configure) configure ;;
  go) go ;;
  ssh) shift; workdir; if [ $# -gt 0 ]; then guest "root@$GUEST_IP" "$@"; else guest -t "root@$GUEST_IP" "PS1='microvm# ' bash --norc -i"; fi ;;
  clean) net_down; echo "Network rules removed" ;;
  *) sed -n '2,12p' "$0"; exit 1 ;;
esac
