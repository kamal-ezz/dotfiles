# Live desktop and installer

This is a local x86-64 UEFI build for Arch Linux. The profile uses Archiso's
baseline GRUB files and Calamares with its stock graphics. It has no release
workflow. The boot and installation paths still need testing in a VM.

## Build on Arch

Use a regular account with subordinate UID and GID ranges and working user
namespaces. Enable multilib in the build host's pacman configuration. Allow
space in /var/tmp for the package builds and extracted system. The build
needs internet access. Use a clean build machine if possible.

```sh
./iso/build.sh
```

The build starts with `sudo pacman -Syu --needed` to upgrade the system and
install Archiso, base-devel, Git, GRUB, ImageMagick, python-yaml and unzip.
Review the transaction before confirming.

With dependencies already installed, `./iso/build.sh --check` generates a temporary profile, verifies the account skeleton and
installer sequence, and asks pacman to resolve official packages without
installing them. The full build also downloads the mpv plugins, checks out
the three AUR revisions in `iso/aur.lock`, and runs makepkg as your user.
Review those recipes first. makepkg may ask to install build dependencies
on the build host. Only the temporary local repository trusts the locally
built packages. The ISO goes in `out/`. The build prints its working
directory for cleanup. Use a fresh work directory for every build.

The image uses the current files referenced by setup.sh, including uncommitted
Git changes on disk. For the two directory links, only paths tracked in
Git are staged. It never clones your home directory. Configurations under
/etc/skel are independent copies. No Git credentials or host account database
are needed. The live desktop runs Hyprland. The installer offers Hyprland
with Quickshell and greetd or KDE Plasma with Plasma Login Manager.
Both desktops are bundled for offline installation. Setup removes unused
desktop packages from the target and keeps shared apps and settings. Bun and Node LTS are packages
in this image. Per-user downloads such as pipx environments are left out.

## Test before using a physical disk

```sh
sudo pacman -S --needed qemu-desktop edk2-ovmf
./iso/vm.sh live out/archlinux-hyprland-*.iso
```

Pass a single ISO filename. The VM uses KVM, 8 GiB RAM, virtio graphics and a
64 GiB sparse test disk under `out/vm/`. Networking is disabled to test
offline installation. The same virtual disk is reused between runs.

1. Confirm the live desktop starts. Test Super+T, Super+Space and Super+W.
2. Press Super+I or search for **Install Arch Linux**. The live session
   has permission to launch the installer as root. Do not use it for private work.
3. Choose Hyprland or KDE Plasma, then select the virtual disk. For the first test use automatic partitioning,
   Btrfs and LUKS2. Confirm the plan shows a separate unencrypted FAT32 EFI
   system partition at /boot (2 GiB recommended). Review the target and
   summary before confirming. Erase disk destroys existing data on that disk.
4. Shut the VM down after installation. Run `./iso/vm.sh installed` to boot
   without the ISO. Verify the passphrase prompt, login, desktop, sudo,
   and that `getent passwd live` returns no account.
5. Repeat with the other desktop, a fresh virtual disk and encryption off. Move the old
   `out/vm` directory aside with QEMU stopped to keep the first installation.

The installer uses GRUB with a conventional kernel and initramfs on /boot.
The separate `setup.sh --plymouth` command targets the original laptop's UKI
layout and should not be run on this installation. The ISO already includes
the Mocha theme. Secure Boot signing and legacy BIOS are outside this profile.
