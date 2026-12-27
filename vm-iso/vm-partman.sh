#!/bin/sh
# Runs in the installer right before partitioning (partman/early_command): the first disk of the VM (vda/sda)
# becomes the system disk. Disk choice and confirmations are answered only if the disk has no partitions;
# a disk with data is never erased without a question.
# Preseed answers from a file (marked as seen, so they are not asked); debconf-set as a fallback
set_answers() {
  if command -v debconf-set-selections >/dev/null; then
    debconf-set-selections /tmp/vm-partman.cfg
  else
    while read -r _ q _ v; do debconf-set "$q" "$v"; done < /tmp/vm-partman.cfg
  fi
}
d=$(list-devices disk | head -n1)
[ -n "$d" ] || exit 0
echo "d-i grub-installer/bootdev string $d" > /tmp/vm-partman.cfg
if list-devices partition | grep -q "^$d"; then
  logger -t vm-partman "$d has partitions, asking before partitioning"
else
  logger -t vm-partman "$d is empty, partitioning it without questions"
  cat >> /tmp/vm-partman.cfg <<SEL
d-i partman-auto/disk string $d
d-i partman-partitioning/confirm_write_new_label boolean true
d-i partman/choose_partition select finish
d-i partman/confirm boolean true
d-i partman/confirm_nooverwrite boolean true
d-i partman-lvm/device_remove_lvm boolean true
d-i partman-md/device_remove_md boolean true
d-i partman-lvm/confirm boolean true
d-i partman-lvm/confirm_nooverwrite boolean true
SEL
fi
set_answers
exit 0
