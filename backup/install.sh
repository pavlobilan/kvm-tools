#!/usr/bin/env bash
# kvm-backup (part of kvm-tools): install or update.
#   curl -fsSL https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/backup/install.sh | sudo bash
set -euo pipefail

REPO="${KVMB_REPO:-https://github.com/pavlobilan/kvm-tools}"
BRANCH="${KVMB_BRANCH:-main}"
# Folder of kvm-backup inside the repository
SUBDIR=backup

PREFIX=/opt/kvm-backup
# Inside the default libvirt storage folder: copied disks land on the same disk as the VMs
DATA_DIR=/var/lib/libvirt/images/kvm-backup
GROUP=kvmbackup

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "run with sudo."
[ -f /etc/debian_version ] || die "only Debian is supported."

export DEBIAN_FRONTEND=noninteractive
PKGS="python3 qemu-utils libvirt-clients acl curl ca-certificates util-linux"
if ! command -v virsh >/dev/null 2>&1 || { [ ! -x /usr/sbin/libvirtd ] && [ ! -x /usr/sbin/virtqemud ]; }; then
  say "libvirt/KVM not found, installing it"
  PKGS="$PKGS libvirt-daemon-system qemu-system-x86 ovmf swtpm swtpm-tools"
fi
say "Installing dependencies"
apt-get update -qq </dev/null
# shellcheck disable=SC2086
apt-get install -y -qq --no-install-recommends $PKGS </dev/null >/dev/null

say "Downloading kvm-backup"
# Use the local copy only when this script is run from a file (not piped from curl)
SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
if [ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/kvmbackup/cli.py" ]; then
  cp -a "$SRC_DIR/." "$TMP/src"
  # Started from the kvm-tools menu, which downloaded the repository itself
  if [ -n "${KVMT_REPO:-}" ]; then
    REPO="$KVMT_REPO"; BRANCH="${KVMT_BRANCH:-main}"; SOURCE=github
  else
    SOURCE=local
  fi
else
  curl -fsSL "$REPO/archive/refs/heads/$BRANCH.tar.gz" -o "$TMP/src.tar.gz" || die "failed to download $REPO"
  mkdir "$TMP/repo" "$TMP/src"
  tar -xzf "$TMP/src.tar.gz" -C "$TMP/repo" --strip-components=1
  [ -d "$TMP/repo/$SUBDIR" ] || die "the downloaded archive does not contain $SUBDIR/."
  cp -a "$TMP/repo/$SUBDIR/." "$TMP/src"
fi
[ -f "$TMP/src/kvmbackup/cli.py" ] || die "the downloaded archive does not contain kvm-backup."

rm -rf "$PREFIX"
mkdir -p "$PREFIX"
cp -a "$TMP/src/kvmbackup" "$TMP/src/uninstall.sh" "$PREFIX/"
rm -rf "$PREFIX/kvmbackup/__pycache__"
# Remember the source so kvm-backup can print the install command for the new server
if [ "${SOURCE:-}" = local ]; then
  echo "local" > "$PREFIX/REPO"
else
  echo "$REPO $BRANCH $SUBDIR/install.sh" > "$PREFIX/REPO"
fi
chown -R root:root "$PREFIX"
chmod -R go-w "$PREFIX"

cat > /usr/local/bin/kvm-backup <<EOF
#!/bin/sh
exec /usr/bin/python3 -I -c 'import sys; sys.path.insert(0, "$PREFIX"); from kvmbackup.cli import main; sys.exit(main())' "\$@"
EOF
chmod 755 /usr/local/bin/kvm-backup

# Group allowed to read disks (old server) and write to $DATA_DIR (new server) via WinSCP
getent group "$GROUP" >/dev/null || groupadd --system "$GROUP"
# Members: the user who ran sudo and every administrator (groups sudo, admin, wheel),
# so WinSCP works even when the installer was run from a root shell
USERS="${SUDO_USER:-}"
for g in sudo admin wheel; do
  USERS="$USERS $(getent group "$g" | cut -d: -f4 | tr ',' ' ' || true)"
done
ADDED=""
for u in $(printf '%s\n' $USERS | sort -u); do
  [ "$u" = root ] && continue
  id "$u" >/dev/null 2>&1 || continue
  id -nG "$u" | tr ' ' '\n' | grep -qx "$GROUP" && continue
  usermod -aG "$GROUP" "$u"
  ADDED="$ADDED $u"
done
if [ -n "$ADDED" ]; then
  say "Added to group $GROUP:$ADDED (takes effect after the next SSH/WinSCP login)"
fi
MEMBERS="$(getent group "$GROUP" | cut -d: -f4)"
if [ -z "$MEMBERS" ]; then
  say "No user is in group $GROUP; WinSCP must log in as root, or add a user: usermod -aG $GROUP <user>"
fi
mkdir -p "$DATA_DIR"
chown root:"$GROUP" "$DATA_DIR"
chmod 2775 "$DATA_DIR"
if ls /var/lib/kvm-backup/*.tar.gz >/dev/null 2>&1; then
  say "Archives from an earlier version are in /var/lib/kvm-backup/; the folder is now $DATA_DIR/"
fi

say "kvm-backup is installed. Start it again any time with: sudo kvm-backup"

# Start the interactive menu; the keyboard is read from /dev/tty because stdin is the curl pipe
if [ -z "${KVMB_NO_MENU:-}" ] && { : </dev/tty; } 2>/dev/null; then
  echo
  /usr/local/bin/kvm-backup </dev/tty || true
fi
