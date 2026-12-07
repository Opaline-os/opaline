#!/usr/bin/bash
# Packs a live root filesystem into a bootable ISO. Runs inside a throwaway
# Fedora container (build/live.sh sets that up) with:
#   /src    the live image's root, read-only
#   /work   scratch space; opaline/ is the system to install, an OCI directory,
#           unless the installer is meant to download it (ONLINE=1 build/live.sh)
#   /out    where the ISO goes
#
#   assemble.sh ARCH OUTPUT_NAME
#
# UEFI only. Secure Boot works because it boots through Fedora's signed shim
# and GRUB, taken from the image itself.
set -euo pipefail

arch="$1"
name="$2"
label=OPALINE

case "$arch" in
    aarch64) efi_arch=aa64 ;;
    x86_64) efi_arch=x64 ;;
    *) echo "assemble.sh: unknown arch '$arch'" >&2; exit 1 ;;
esac

dnf -y -q install squashfs-tools xorriso dosfstools mtools policycoreutils >/dev/null

rootfs=/work/rootfs
iso=/work/iso
rm -rf "$rootfs" "$iso"
mkdir -p "$rootfs" "$iso/LiveOS" "$iso/images/pxeboot" "$iso/EFI/BOOT"

echo "== copying the root filesystem"
# -a keeps file capabilities and the like; labels get redone below anyway.
# /sysroot holds the image's own ostree repo (a second copy of everything,
# for deployments); a live system doesn't deploy, so it stays behind
for entry in /src/* /src/.[!.]*; do
    if [[ -e "$entry" && "$entry" != /src/sysroot ]]; then cp -a "$entry" "$rootfs/"; fi
done
mkdir -p "$rootfs/sysroot"

echo "== labeling it for SELinux"
setfiles -F -r "$rootfs" "$rootfs/etc/selinux/targeted/contexts/files/file_contexts" "$rootfs"

kver="$(ls "$rootfs/usr/lib/modules" | head -1)"
cp "$rootfs/usr/lib/modules/$kver/vmlinuz" "$iso/images/pxeboot/vmlinuz"
# moved, not copied: the running live system never reads its own initramfs,
# and it's a couple hundred MB that compresses to nothing
mv "$rootfs/usr/lib/modules/$kver/initramfs.img" "$iso/images/pxeboot/initrd.img"

echo "== squashing it ($(du -sh "$rootfs" | cut -f1) before)"
mksquashfs "$rootfs" "$iso/LiveOS/squashfs.img" -comp zstd -Xcompression-level 15 -b 1M -noappend -quiet
rm -rf "$rootfs"

if [[ -d /work/opaline ]]; then
    mv /work/opaline "$iso/images/opaline"
fi

echo "== boot files"
# newer bootupd keeps each package's EFI files in /usr/lib/efi/<pkg>/<ver>/,
# older images had them all in /usr/lib/bootupd/updates/EFI
efi_src=()
for dir in /src/usr/lib/efi /src/usr/lib/bootupd/updates/EFI; do
    if [[ -d "$dir" ]]; then efi_src+=("$dir"); fi
done
find_efi() { find "${efi_src[@]}" -iname "$1" 2>/dev/null | sort -V | tail -1; }
shim="$(find_efi "shim$efi_arch.efi")"
grub="$(find_efi "grub$efi_arch.efi")"
mm="$(find_efi "mm$efi_arch.efi")"
[[ -n "$shim" && -n "$grub" ]] || { echo "assemble.sh: no shim/grub EFI binaries in the image (looked in ${efi_src[*]:-nowhere})" >&2; exit 1; }

boot_name="BOOT${efi_arch^^}.EFI"
args="root=live:CDLABEL=$label rd.live.image rd.live.overlay.overlayfs=1 quiet rhgb splash plymouth.ignore-serial-consoles"
grubcfg=/work/grub.cfg
cat > "$grubcfg" <<EOF
set default=0
set timeout_style=hidden
set timeout=2
search --no-floppy --set=root --label $label

menuentry 'Start Opaline' {
    linux /images/pxeboot/vmlinuz $args
    initrd /images/pxeboot/initrd.img
}
menuentry 'Start Opaline (basic graphics)' {
    linux /images/pxeboot/vmlinuz $args nomodeset
    initrd /images/pxeboot/initrd.img
}
EOF

# shim looks for grub next to itself; Fedora's grub then reads grub.cfg from
# its own folder or /EFI/fedora, so it goes in both
stage_efi() {
    local dest="$1"
    mkdir -p "$dest/EFI/BOOT" "$dest/EFI/fedora"
    cp "$shim" "$dest/EFI/BOOT/$boot_name"
    cp "$grub" "$dest/EFI/BOOT/grub$efi_arch.efi"
    [[ -n "$mm" ]] && cp "$mm" "$dest/EFI/BOOT/mm$efi_arch.efi"
    cp "$grubcfg" "$dest/EFI/BOOT/grub.cfg"
    cp "$grubcfg" "$dest/EFI/fedora/grub.cfg"
}
stage_efi "$iso"
stage_efi /work/esp

efiboot=/work/efiboot.img
rm -f "$efiboot"
mkfs.vfat -C -n OPALINEEFI "$efiboot" $((($(du -sk /work/esp | cut -f1) + 2048) / 1024 * 1024)) >/dev/null
mcopy -s -i "$efiboot" /work/esp/EFI ::/
rm -rf /work/esp

echo "== making $name"
xorriso -as mkisofs \
    -iso-level 3 -full-iso9660-filenames -joliet -joliet-long -rational-rock \
    -volid "$label" \
    -partition_offset 16 \
    -append_partition 2 C12A7328-F81F-11D2-BA4B-00A0C93EC93B "$efiboot" \
    -appended_part_as_gpt \
    -e --interval:appended_partition_2:all:: -no-emul-boot \
    -output "/out/$name" "$iso" 2>&1 | grep -vE "^xorriso : UPDATE|^Drive current|^Media current|^Media status|^Media summary|^Added to ISO" || true

rm -rf "$iso" "$efiboot" "$grubcfg"
[[ -s "/out/$name" ]] || { echo "assemble.sh: xorriso didn't produce /out/$name" >&2; exit 1; }
ls -lh "/out/$name"
