# kvm-tools

Tools for KVM/libvirt hosts on Debian, started from one menu:

1. **Create a virtual machine** (`create-vm/new-vm.sh`)
2. **Back up or restore virtual machines** (`backup/`, the `kvm-backup` program)
3. **Build a KVM host installation ISO** (`host-iso/build-iso.sh`)
4. **Build a Debian VM installation ISO** (`vm-iso/build-iso.sh`)

<!-- iso-link-start -->
**Latest host ISO:** [debian-13.8.0-kvmhost-github-v7.iso](https://github.com/pavlobilan/kvm-tools/releases/download/host-v7/debian-13.8.0-kvmhost-github-v7.iso) ([SHA256SUMS](https://github.com/pavlobilan/kvm-tools/releases/download/host-v7/SHA256SUMS))
<!-- iso-link-end -->

<!-- vm-iso-link-start -->
**Latest VM ISO:** [debian-13.8.0-vm-github-v6.iso](https://github.com/pavlobilan/kvm-tools/releases/download/vm-v6/debian-13.8.0-vm-github-v6.iso) ([SHA256SUMS](https://github.com/pavlobilan/kvm-tools/releases/download/vm-v6/SHA256SUMS))
<!-- vm-iso-link-end -->

## Quick start

Run as root on the KVM host (`wget` is present on a host installed with the ISO from this repository, `curl` is not):

```bash
wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash
```

With `curl`:

```bash
curl -fsSL https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash
```

The script downloads the repository to a temporary folder and asks which operation to run:

```text
kvm-tools
  1) Create a virtual machine
  2) Back up or restore virtual machines
  3) Build a KVM host installation ISO
  4) Build a Debian VM installation ISO
  0) Exit
```

To skip the menu, pass `vm`, `backup`, `iso` or `vm-iso`; further arguments go to the tool:

```bash
wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash -s -- backup
```

A VM can be created with one command, without questions (see [Parameters](#parameters)):

```bash
wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash -s -- vm --name vm01 --cpu 2 --mem 4 --disks 40,100 --net br0 --iso none --yes
```

From a clone:

```bash
git clone https://github.com/pavlobilan/kvm-tools.git
cd kvm-tools
sudo ./kvm-tools.sh          # menu
sudo ./kvm-tools.sh vm       # create a VM without the menu
./kvm-tools.sh iso kvm-test  # build /srv/kvm-iso/kvm-test.iso (sudo is used only where needed)
```

To always run a reviewed version, replace `main` with a commit hash in the URL, and run the script with `KVMT_BRANCH=<branch>` to download another branch.

Each tool can also be run on its own, as shown in its section.

| Folder | Tool |
| --- | --- |
| `kvm-tools.sh` | Menu |
| `create-vm/` | Creating a VM |
| `backup/` | Backup and migration of VMs (`kvm-backup`) |
| `host-iso/` | Building the KVM host ISO |
| `vm-iso/` | Building the Debian VM installation ISO |

---

## 1. Create a virtual machine

Interactive script that creates a KVM/libvirt virtual machine on a Debian host (e.g. one installed with the [KVM host ISO](#3-kvm-host-installation-iso)). The created VM appears in Cockpit (Virtual machines).

### Run on its own

```bash
wget -qO /tmp/new-vm.sh https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/create-vm/new-vm.sh && sudo bash /tmp/new-vm.sh
```

Or without saving to disk (answers are read from the terminal):

```bash
wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/create-vm/new-vm.sh | sudo bash
```

At the end the script asks whether to start the VM (Enter = yes).

### Parameters

Every question can be answered with a parameter. Questions without a parameter are asked as usual; with `--yes` their defaults are taken instead, so the script runs without questions (also from another program or on a schedule). A parameter with an invalid value stops the script before anything is created. `--help` lists the parameters.

| Parameter | Meaning |
|---|---|
| `--name NAME` | VM name (default `VM01`) |
| `--folder PATH` | folder for virtual machines; a `NAME` subfolder is created in it (default `/var/lib/libvirt/images`) |
| `--cpu N` | vCPU count (default 4, at most the host's logical processors) |
| `--mem GB` | memory, GB (default 8) |
| `--disks SIZES` | disk sizes in GB separated by commas, one per disk (default `60,200`) |
| `--os linux\|windows` | guest OS type (default `linux`) |
| `--net NAME\|none` | host bridge or libvirt network (default `br0`), or no network |
| `--secure-boot`, `--no-secure-boot` | UEFI Secure Boot with Microsoft keys (default off) |
| `--tpm`, `--no-tpm` | virtual TPM 2.0 (default off) |
| `--iso MODE` | `debian-auto` (unattended Debian install), `debian` (standard installer), `none`, or a path to another ISO file; default `debian-auto` for Linux |
| `--hostname NAME` | unattended install: hostname (default: the VM name in lowercase) |
| `--domain DOMAIN` | unattended install: domain (default none) |
| `--user NAME` | unattended install: user name (required with `--yes`) |
| `--password-file FILE` | unattended install: file whose first line is the password (at least 8 characters) |
| `--guests-shutdown`, `--no-guests-shutdown` | host-wide: shut down guests on host shutdown and do not restart them on boot (default yes) |
| `--start`, `--no-start` | start the VM after creating it (default yes) |
| `--console`, `--no-console` | watch the unattended installation in this terminal (no with `--yes`) |
| `-y`, `--yes` | take the default for every setting not given as a parameter |

The password is not accepted as a parameter, because the command line is visible in the shell history and to other users (`ps`). Without `--password-file` it is asked in the terminal, also with `--yes`; without a terminal `--password-file` is required. Delete the file after use.

With `--yes` a Windows VM needs `--iso PATH` or `--iso none`, and the unattended Debian install needs `--user`.

Linux VM with the unattended Debian install; the password is asked in the terminal:

```bash
wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash -s -- vm --name web01 --cpu 2 --mem 4 --disks 40 --user admin --domain example.com --yes
```

Windows VM with Secure Boot and TPM from an ISO file, not started:

```bash
wget -qO- https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/kvm-tools.sh | sudo bash -s -- vm --name win01 --os windows --cpu 4 --mem 8 --disks 80,200 --secure-boot --tpm --iso /var/lib/libvirt/images/iso/windows.iso --no-start --yes
```

The parameters follow `vm`. From a clone or a downloaded `new-vm.sh` the same parameters are passed directly: `sudo bash new-vm.sh --name web01 --yes`.

### After the unattended Debian installation

The install image holds the password hash, so remove it once Debian is installed.

Leave the VM console with `Ctrl+]` to return to the host (the prompt shows the host name again). If `Ctrl+]` does not work, you are connected to the VM over SSH: type `exit` and connect to the host. Then run on the host:

```plaintext
# Detach the install image from the VM and delete it
virsh change-media <VMName> sda --eject --config && rm -f /var/lib/libvirt/images/<VMName>/<VMName>-install.iso
```

The script prints this command with the actual VM name and path at the end.

### What it configures

- vCPU: asked at runtime, from 1 to the host's logical processor count (default 4, or the host maximum if lower); CPU model `host-passthrough`
- Memory: static, size asked at runtime (default 8 GB, limited to host memory)
- Disks: number and sizes asked at runtime (default 2 disks: 60 GB and 200 GB), all thin-provisioned qcow2 with `discard=unmap`
- Guest OS: Linux (virtio disks and network) or Windows (SATA disks, e1000e network, installs without extra drivers)
- Firmware: UEFI, machine type q35
- Secure Boot: asked at runtime, off by default; when enabled, Microsoft keys are enrolled (Windows and Linux with shim)
- Virtual TPM 2.0: asked at runtime, off by default (installs `swtpm` if missing)
- Network: a host bridge (`br0` by default, same LAN as the host) or a libvirt network (NAT or isolated), or no network
- Static MAC address from the libvirt range `52:54:00:xx:xx:xx`, unique among VMs on the host
- Autostart with the host: off
- Host shutdown: guests are shut down, not saved, and not restarted on boot (`ON_SHUTDOWN=shutdown`, `ON_BOOT=ignore` in `/etc/default/libvirt-guests`); this is a host-wide setting, asked only if it differs
- Installation ISO (for Linux guests a menu, for Windows a file path):
  - **Debian, unattended install**: hostname (default: the VM name), domain, user name and password are asked in the terminal where the script runs (the password twice, not shown); nothing has to be entered in the VM console. An install image with these answers is built from the latest Debian netinst into the VM folder (`<VMName>-install.iso`), as for the KVM host ISO but without the KVM host part. The installer starts by itself and runs on the serial console, so it can be watched in the same SSH session (the script offers this after starting the VM; exit with Ctrl+]). The first disk of the VM becomes the system disk (LVM on the whole disk); it is partitioned without confirmation only if it is empty, otherwise the installer asks. The other disks are left untouched. Installed: SSH server, sudo (root login disabled), `qemu-guest-agent`, `curl`, login on the serial console, time zone Europe/Kyiv, full upgrade. The ISO boots after the disks, so after the installation the VM starts Debian even with the ISO attached
    - Security: the password is not stored anywhere; only its SHA-512 hash is put into the install image, which is readable by root only. Remove the image after the installation (the script prints the command): `virsh change-media <VMName> sda --eject --config && rm -f <VMFolder>/<VMName>-install.iso`
  - **Debian, standard installer**: the latest Debian netinst as it is
  - **Another ISO file** (Tab completes paths), attached as the first boot device
  - The Debian netinst is downloaded from `cdimage.debian.org` to `/var/lib/libvirt/images/iso`; if the current image is already there and its SHA256 matches, it is reused; without internet access the newest image already in the folder is used
- Serial console (`virsh console <VMName>`), VNC console for Cockpit, QEMU guest agent channel
- Optional start of the VM after creation (default: yes)

Nested virtualization works when it is enabled in the host's `kvm_intel`/`kvm_amd` module; the summary shows whether it is.

### Folder layout

```text
<Folder>/<VMName>/
├── <VMName>.qcow2
├── <VMName>-Data.qcow2
└── <VMName>-Data2.qcow2 ...
```

The folder is asked at runtime; the default (`/var/lib/libvirt/images`) is pre-filled and can be edited (Tab completes paths). If the folder already contains a subfolder with the VM name, the script asks for another folder. The UEFI variables (and TPM state, if enabled) are kept by libvirt in `/var/lib/libvirt/qemu/nvram` and `/var/lib/libvirt/swtpm`.

If creating the VM fails, the created disks and the VM folder are removed.

### Requirements

- Debian 12 or 13 with libvirt and QEMU/KVM
- Packages `virtinst`, `qemu-utils`, `ovmf`; `curl` for downloading Debian, `xorriso`, `cpio` and `openssl` for the unattended install (the script offers to install missing ones)
- Run as root

### Defaults

Edit the variables at the top of `create-vm/new-vm.sh` to change defaults:

| Variable | Default | Meaning |
|---|---|---|
| `DEFAULT_CPU` | `4` | vCPU count |
| `DEFAULT_MEM_GB` | `8` | memory, GB |
| `DEFAULT_DISKS` | `2` | number of disks |
| `DEFAULT_SIZES_GB` | `(60 200)` | sizes of disk 1, 2, ..., GB |
| `EXTRA_DISK_GB` | `100` | size of further disks, GB |
| `DEFAULT_ROOT` | `/var/lib/libvirt/images` | folder for virtual machines |
| `DEFAULT_BRIDGE` | `br0` | network selected by default |
| `ISO_DIR` | `/var/lib/libvirt/images/iso` | folder for the downloaded Debian netinst |
| `DEBIAN_URL` | `https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/` | where the latest Debian netinst is looked up |

---

## 2. Back up and restore virtual machines

Full backup and migration of KVM/libvirt virtual machines between Debian servers: configuration, disks and the whole snapshot tree, including branches. Runs in the terminal and depends only on the Python 3 standard library, `virsh` and `qemu-img` (no Cockpit, no Debian Python packages).

### Install (on both servers)

Run all commands on the KVM host (the Debian server running libvirt), not inside a virtual machine.

Choose **2) Back up or restore virtual machines** in the [menu](#quick-start), or install `kvm-backup` on its own. Install `curl` first (minimal Debian does not include it):

```
sudo apt install -y curl
```

Then install kvm-backup:

```
curl -fsSL https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/backup/install.sh | sudo bash
```

When the installation finishes, the interactive menu opens automatically: choose **1) Back up VMs** or **2) Restore VMs**. No separate command is needed after installing. Every stage is shown as a numbered step and asks only when a choice is needed.

The user who runs `sudo` and every administrator (members of the `sudo`, `admin` or `wheel` group) are added to the `kvmbackup` group, also when the installer is run from a root shell. This lets WinSCP read and write the needed files without root (takes effect after the next login).

### Run again (already installed)

```
sudo kvm-backup
```

This opens the same menu. To skip the menu:

```
sudo kvm-backup backup
sudo kvm-backup restore
```

Running the install command (or menu item 2) again updates kvm-backup to the latest version and also opens the menu.

### Back up (old server)

1. **Choose virtual machines:** one or several, for example `2`, `1 3` or a range `1-3`.
2. **Review the VMs** (state, snapshot tree, disk files). A running VM is never shut down by the tool: it asks you to shut it down and checks again. Then it asks whether to calculate SHA-256 checksums (default: yes).
3. **Create the backups.** If chosen, a SHA-256 checksum of every disk and snapshot file is calculated, and the configuration of each VM is saved to its own archive: `/var/lib/libvirt/images/kvm-backup/<VM>_<date>.tar.gz`. Backups are independent of each other.
4. **Copy the files to the new server.** The tool shows the commands that install kvm-backup on the new server (`sudo apt install -y curl`, then the install command; this creates the target directory), every file to copy with its source directory and the target directory (`/var/lib/libvirt/images/kvm-backup/`). Copy them with WinSCP while the VMs stay shut off; after Enter, temporary read access is removed and the tool reports whether the VMs stayed off.

#### If the connection is lost during copying

Two connections are involved in step 4: the SSH session where kvm-backup waits for Enter, and WinSCP.

**The SSH session with kvm-backup is lost** (or Ctrl+C is pressed):

- kvm-backup removes the temporary read access of the `kvmbackup` group right away and exits.
- The VM stays shut off, its disk files are not changed, and the archive is kept in `/var/lib/libvirt/images/kvm-backup/`.
- The file WinSCP is copying at that moment usually finishes, because it is already open; the next files fail with `Permission denied`.

To continue, connect again and run `sudo kvm-backup backup` for the same VM. It creates a new archive and grants access again. Copy the new archive to the new server and delete the old one there. Disk files already copied do not need to be copied again if the VM was not started in between: the restore confirms this with the checksums.

The VM can now be started again safely; kvm-backup did not change it. The copy on the new server is then outdated, because a running VM changes its disk files, and the restore will report a checksum mismatch and change nothing. To migrate later, shut the VM down again, run a new backup and copy the files from the new list.

To keep the session alive after a lost connection, run the backup inside `tmux` or `screen` and reattach to it (`tmux attach`).

**WinSCP is disconnected:** kvm-backup keeps waiting and access stays granted. The new server is left with an incomplete `*.filepart` file; reconnect and copy again (WinSCP offers to resume or overwrite). A damaged copy is detected by the checksum check before the restore changes anything.

### Restore (new server)

Steps 3–6 run for each selected VM in turn. If checksums are not verified (`--no-verify` or an archive without checksums), the tool waits for Enter after each step; entering 0 cancels and rolls back the changes made for the VM being restored.

1. **Choose backup archives** from `/var/lib/libvirt/images/kvm-backup/`: one or several (one per VM), the same way as on the old server. If there is only one backup, it is selected automatically. The tool waits if nothing has been copied yet.
2. **Check files.** Every file listed in the archive is checked for presence and size; missing files are listed and the check can be repeated after copying them. When all files are present, the restore starts without asking (Ctrl+C cancels it and rolls back the VM being restored).
3. **Verify checksums.** If all files match, the restore runs to the end without further questions; on a mismatch it stops before anything is changed.
4. **Place disk files** at their original paths.
5. **Create the VM** in libvirt (links between disk files, NVRAM, networks, storage pool).
6. **Restore snapshots**, including branches and the current snapshot.
7. **Result:** disks, snapshot tree, current snapshot, VM state. The VM appears in Cockpit, ready to start.

### Where the files go

On both servers kvm-backup uses one folder: `/var/lib/libvirt/images/kvm-backup/`.

- Old server: the configuration archives are saved there.
- New server: the archives **and** the disk files are copied there with WinSCP. The restore checks them and then moves the disks to their original paths (for example `/var/lib/libvirt/images/`).

The folder is inside the default libvirt storage folder on purpose: the copied disks are on the same disk as the restored VMs, so moving them into place takes no time and no extra space. Cockpit shows it as a volume `kvm-backup` in the storage pool of `/var/lib/libvirt/images` (usually named `default`).

The step that lists the files to copy shows the total size; the new server needs at least that much free space in this folder.

### Checksums

- During backup, the SHA-256 checksum and size of every disk and snapshot file are stored in `manifest.json` inside the archive. Checksums are optional (asked in step 2, default yes, or skipped with `--no-checksum`); without them the restore checks only presence and size of the files.
- During restore, every file is checked for presence and size, then its SHA-256 is compared with the archive. On a mismatch the restore stops before anything is changed on the server.
- Not covered by a separate checksum: ISO images (optional), the configuration archive itself (protected only by the gzip integrity check) and the result of copying disks between different file systems on the new server.

### Screenshots

Backup on the old server:

![Backup](backup/docs/backup.png)

Restore on the new server:

![Restore](backup/docs/restore.png)

Restore stopped because a copied file is damaged:

![Damaged file](backup/docs/restore-damaged-file.png)

### Limitations

- Only file-based disks (qcow2, raw) are migrated; block devices (LVM) are reported and skipped.
- Network bridges (`br0` etc.) must exist on the new server.
- Snapshots with saved memory may fail to revert on a host with a different CPU or a much older QEMU.

### Uninstall

```
sudo /opt/kvm-backup/uninstall.sh
```

---

## 3. KVM host installation ISO

Builds a Debian ISO that installs a KVM host.

The ISO is [rebuilt automatically](https://github.com/pavlobilan/kvm-tools/releases/latest) after every change of the files in `host-iso/` and monthly with the latest Debian stable release; the link at the top of this page is updated with it. The file is named `debian-<version>-kvmhost-github-v<build number>.iso`. Every build is a separate [release](https://github.com/pavlobilan/kvm-tools/releases) (`host-v<build number>`); releases older than 3 months are deleted, but the 3 newest are always kept. Check the download with `SHA256SUMS` from the same release.

### Build it yourself

Run on any Debian/Ubuntu machine or in WSL: choose **3) Build a KVM host installation ISO** in the [menu](#quick-start), or run the builder on its own:

```bash
curl -fsSL https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/host-iso/build-iso.sh | bash
```

At the start the script asks the ISO file name; press Enter to keep the default `debian-<version>-kvmhost.iso`. A file with the same name is overwritten. The ISO is saved to the shared folder `/srv/kvm-iso`:

```
/srv/kvm-iso/debian-<version>-kvmhost.iso
```

Nothing else is asked during the build, so one ISO can be used for any number of servers.

### What is asked

In the installer:

- hostname (default `kvmhost`) and domain;
- user name and password (the user is added to the `sudo` group, root login is disabled);
- whether to encrypt the disks (default **No**) and, if yes, the passphrase;
- the system disk.

On the first boot:

- the disk for VM images, and a confirmation that it will be erased;
- with encryption, a passphrase for the images disk.

### What is configured automatically

- LVM on the whole system disk (encrypted LVM if chosen);
- SSH, sudo, full upgrade, time zone Europe/Kyiv;
- KVM, libvirt, Cockpit;
- the images disk formatted as ext4 (label `vmstore`) and mounted at `/var/lib/libvirt/images`;
- libvirt storage pool `default`;
- AppArmor disabled for QEMU (`security_driver = "none"`): libvirt 11.3 in Debian 13 blocks deleting external snapshots otherwise (fixed in libvirt 12.1.0);
- login on serial port `ttyS0`;
- boot progress shown on the console (systemd status lines);
- GRUB menu of the installed system shown for 2 s;
- bridge `br0` under NetworkManager with the NIC's MAC and a MAC-based DHCP Client ID;
- the Cockpit address with the IP and port on the console login screen.

### Install

1. Attach the ISO to the VM as a CD, or write it to a USB stick (Rufus: DD mode, or `dd`).
2. Boot from it and press Enter: the boot menu has only **Install**. It waits without a timeout, so a disk left attached does not start a new installation.
3. Answer the installer questions. The rest of the installation runs without questions; at the end the installer ejects the ISO and reboots the server. Remove a USB stick if you used one.
4. On the first boot, select the disk for VM images on the console (tty1) and confirm erasing it. If the disk already has a `vmstore` partition from a previous installation, you can keep its data instead.
5. The console shows the MAC and waits without a timeout. Reserve an IP for this MAC on the router and clear the Client ID field there (after the move to `br0` the server sends a new Client ID, and a reservation with the old one may leave it without an IP), then press Enter to reboot.
6. After the reboot the console login screen shows the Cockpit address and the same reminder, e.g. `Cockpit: https://192.0.2.10:9090`.
7. Open the Cockpit address, log in and turn on administrative access.

If the first-boot setup was cancelled, run it again with `sudo kvm-setup`.

With encryption, the images disk is unlocked at boot by a key file on the system disk; its passphrase is needed only to keep the data after a reinstall. The system disk passphrase is asked on every boot.

### Check

```bash
# Images directory is on the selected disk
findmnt /var/lib/libvirt/images

# Pool "default" is active and autostarted
sudo virsh pool-list --all

# br0 has the IP
ip -br a show br0
```

### Build details

The script installs `xorriso`, `cpio` and `wget` if they are missing, creates `/srv/kvm-iso` (with `sudo` the first time), downloads the current Debian netinst, verifies its SHA256 and builds the ISO. The folder and files are readable by all users and owned by the user who runs the build, also when run with `sudo -i`.

| File | Location |
| --- | --- |
| Built ISO | `/srv/kvm-iso/<name>.iso`, default `debian-<version>-kvmhost.iso` |
| Original Debian netinst (kept for the next build) | `/srv/kvm-iso/debian-<version>-amd64-netinst.iso` |

To use another folder, set `OUTDIR`, e.g. `curl ... | OUTDIR=/data/iso bash`.

In WSL, open the folder in Windows Explorer at `\\wsl$\<distribution>\srv\kvm-iso`, or copy the ISO to Windows:

```bash
# Copy the ISO to the Windows Downloads folder (replace <WINUSER> with the folder name in C:\Users)
cp /srv/kvm-iso/debian-<version>-kvmhost.iso /mnt/c/Users/<WINUSER>/Downloads/
```

From a clone:

```bash
./host-iso/build-iso.sh            # asks the ISO file name
./host-iso/build-iso.sh kvm-test   # writes /srv/kvm-iso/kvm-test.iso without asking
```

### Files

| File | Purpose |
| --- | --- |
| `host-iso/build-iso.sh` | Builds the ISO: embeds `preseed.cfg` into the installer initrd and adds the first-boot files |
| `host-iso/preseed.cfg` | Installer answers |
| `host-iso/installer.templates` | Installer texts: whether to encrypt the disks, and which disk is the system disk |
| `host-iso/kvm-setup.sh` | First-boot setup, installed as `/usr/local/sbin/kvm-setup` |
| `host-iso/kvm-setup.service` | Runs `kvm-setup` once on tty1 |
| `.github/workflows/build-iso.yml` | Builds the ISO on GitHub and publishes it as a release |

## 4. Debian VM installation ISO

Builds a Debian ISO for installing a virtual machine on KVM/libvirt, Hyper-V or another hypervisor: the same unattended setup as the KVM host ISO, without the KVM host part. The ISO holds no passwords, so one ISO can be used for any number of VMs.

The ISO is rebuilt automatically on GitHub after every change of the files in `vm-iso/` and monthly with the latest Debian stable release; the link at the top of this page is updated with it. The file is named `debian-<version>-vm-github-v<build number>.iso`, and every build is a separate release `vm-v<build number>`; releases older than 3 months are deleted, but the 3 newest are always kept. Check the download with `SHA256SUMS` from the same release.

### Build it yourself

Run on any Debian/Ubuntu machine or in WSL: choose **4) Build a Debian VM installation ISO** in the [menu](#quick-start), or run the builder on its own:

```bash
curl -fsSL https://raw.githubusercontent.com/pavlobilan/kvm-tools/main/vm-iso/build-iso.sh | bash
```

The script asks the ISO file name (Enter keeps the default `debian-<version>-vm.iso`) and saves the ISO to `/srv/kvm-iso`, like the KVM host ISO (`OUTDIR` sets another folder). From a clone: `./vm-iso/build-iso.sh [name]`.

### Install

1. Attach the ISO to the VM as a CD/DVD and start the VM.
2. Open the VM console: Cockpit (Virtual machines > the VM > Console), Hyper-V Manager (Connect) or virt-viewer.
3. Press Enter in the boot menu: it has only **Install** and waits without a timeout, so an ISO left attached does not start a new installation.
4. Answer the installer questions: hostname (default `debian`), domain, user name and password. If the first disk of the VM is not empty, the installer also asks how to partition it; an empty first disk is used without questions, and other disks are left untouched.
5. The rest runs without questions; at the end the installer ejects the ISO and reboots into Debian.

### What is configured

- language English, time zone Europe/Kyiv, network via DHCP;
- root login disabled, the user is added to the `sudo` group;
- LVM on the whole first disk;
- SSH server, `sudo`, `qemu-guest-agent`, `curl`; on Hyper-V also `hyperv-daemons` (integration services);
- full upgrade during the installation;
- login on the screen and on serial port `ttyS0` (`virsh console`); boot progress shown; GRUB menu for 2 s.

Compared with the Debian ISO as it is, the installer asks only the questions above instead of language, location, keyboard, network, mirror, root password, partitioning, software selection and boot loader.

### Files

| File | Purpose |
| --- | --- |
| `vm-iso/build-iso.sh` | Builds the ISO: embeds `preseed.cfg` and `vm-partman.sh` into the installer initrd |
| `vm-iso/preseed.cfg` | Installer answers |
| `vm-iso/vm-partman.sh` | Picks the first disk of the VM as the system disk; partitions it without questions only if it is empty |
| `.github/workflows/build-vm-iso.yml` | Builds the ISO on GitHub and publishes it as a release |

## License

MIT
