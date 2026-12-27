#!/bin/bash
# kvm-tools: one entry point for the KVM/libvirt tools of this repository.
#   1) create a virtual machine            (create-vm/new-vm.sh)
#   2) back up or restore virtual machines (backup/, installs or updates kvm-backup and opens its menu)
#   3) build a KVM host installation ISO   (host-iso/build-iso.sh)
#   4) build a Debian VM installation ISO  (vm-iso/build-iso.sh)
#
# Run without saving to disk:
#   wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash
# Skip the menu with an argument (vm, backup, iso or vm-iso), e.g.:
#   wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash -s -- backup
# From a clone of the repository:
#   sudo ./kvm-tools.sh [vm|backup|iso|vm-iso] [arguments of the tool]
# The whole script is a function, so it also works when piped from wget/curl.

main() {
set -uo pipefail

REPO=${KVMT_REPO:-https://github.com/pavlobilan/kvm-tools}
BRANCH=${KVMT_BRANCH:-main}

RED=$'\e[31m'; BOLD=$'\e[1m'; RESET=$'\e[0m'
die() { printf '%s\n' "${RED}Error: $*${RESET}" >&2; exit 1; }

# Run a command as root: directly when already root, otherwise through sudo
as_root() {
  if [ "$(id -u)" -eq 0 ]; then "$@"
  elif command -v sudo >/dev/null; then sudo "$@"
  else die "run as root: sudo bash $0"
  fi
}

# --- Operation: from the first argument, or asked in the menu ---
OP=${1:-}
[ $# -gt 0 ] && shift
if [ -z "$OP" ]; then
  { : </dev/tty; } 2>/dev/null || die "no terminal to ask the operation; pass vm, backup, iso or vm-iso as an argument."
  echo "${BOLD}kvm-tools${RESET}"
  echo "  1) Create a virtual machine"
  echo "  2) Back up or restore virtual machines"
  echo "  3) Build a KVM host installation ISO"
  echo "  4) Build a Debian VM installation ISO"
  echo "  0) Exit"
  while true; do
    read -r -p "Choose an operation [1-4, 0 = exit]: " OP </dev/tty || { echo; exit 1; }
    OP=${OP//[[:space:]]/}
    case $OP in
      1|2|3|4) break ;;
      0) exit 0 ;;
    esac
    echo "  Enter 1, 2, 3, 4 or 0."
  done
fi
case $OP in
  1|vm|create|new-vm) OP=vm ;;
  2|backup|restore|kvm-backup) OP=backup ;;
  3|iso|build-iso) OP=iso ;;
  4|vm-iso) OP=vm-iso ;;
  *) die "unknown operation '$OP'; use vm, backup, iso or vm-iso." ;;
esac

# --- Repository files: from the clone next to this script, or downloaded ---
SELF=$(readlink -f "${BASH_SOURCE[0]:-}" 2>/dev/null || true)
FROM_GITHUB=no
if [ -n "$SELF" ] && [ -f "$SELF" ] && [ -f "$(dirname "$SELF")/create-vm/new-vm.sh" ]; then
  SRC=$(dirname "$SELF")
else
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT
  ARCHIVE="$REPO/archive/refs/heads/$BRANCH.tar.gz"
  echo "Downloading kvm-tools..."
  if command -v curl >/dev/null; then
    curl -fsSL "$ARCHIVE" -o "$TMP/src.tar.gz" || die "failed to download $ARCHIVE"
  elif command -v wget >/dev/null; then
    wget -qO "$TMP/src.tar.gz" "$ARCHIVE" || die "failed to download $ARCHIVE"
  else
    die "neither curl nor wget is installed: sudo apt install -y wget"
  fi
  mkdir "$TMP/src"
  tar -xzf "$TMP/src.tar.gz" -C "$TMP/src" --strip-components=1 || die "the downloaded archive is damaged."
  SRC=$TMP/src
  FROM_GITHUB=yes
fi

echo
case $OP in
  vm)
    [ -f "$SRC/create-vm/new-vm.sh" ] || die "create-vm/new-vm.sh not found."
    as_root bash "$SRC/create-vm/new-vm.sh" "$@"
    ;;
  backup)
    [ -f "$SRC/backup/install.sh" ] || die "backup/install.sh not found."
    # Tell the installer where it came from, so kvm-backup prints the right install command for the new server
    if [ "$FROM_GITHUB" = yes ]; then
      as_root env KVMT_REPO="$REPO" KVMT_BRANCH="$BRANCH" bash "$SRC/backup/install.sh"
    else
      as_root bash "$SRC/backup/install.sh"
    fi
    ;;
  iso)
    [ -f "$SRC/host-iso/build-iso.sh" ] || die "host-iso/build-iso.sh not found."
    bash "$SRC/host-iso/build-iso.sh" "$@"
    ;;
  vm-iso)
    [ -f "$SRC/vm-iso/build-iso.sh" ] || die "vm-iso/build-iso.sh not found."
    bash "$SRC/vm-iso/build-iso.sh" "$@"
    ;;
esac
}

main "$@"
