#!/bin/bash
# Läuft auf dem Build-Host: erzeugt hybrides BIOS/UEFI-ISO mit casper-Live-System
set -e
cd "$(dirname "$0")/.."
C=chroot; I=image; OUT=out/virtualschool-os-24.04-amd64.iso
rm -rf ./image; mkdir -p $I/casper $I/boot/grub $I/.disk out

KV=$(ls $C/boot/vmlinuz-* | sort -V | tail -1); KV=${KV##*/vmlinuz-}
cp $C/boot/vmlinuz-$KV   $I/casper/vmlinuz
cp $C/boot/initrd.img-$KV $I/casper/initrd

# Paketliste + Größe für casper
chroot $C dpkg-query -W --showformat='${Package} ${Version}\n' > $I/casper/filesystem.manifest
du -sx --block-size=1 $C | cut -f1 > $I/casper/filesystem.size
echo "Virtualschool OS 24.04 LTS amd64 ($(date +%Y%m%d))" > $I/.disk/info

for d in run sys proc dev/pts dev; do umount -lf $C/$d 2>/dev/null || true; done
find ./chroot/tmp ./chroot/var/lib/apt/lists -mindepth 1 -delete; find ./chroot/var/cache/apt/archives -name "*.deb" -delete
: > $C/etc/machine-id
# DNS im fertigen System über systemd-resolved (NetworkManager liefert die Server per DHCP);
# die beim Build kopierte resolv.conf des Build-Hosts darf nicht ins Image
rm -f $C/etc/resolv.conf && ln -s ../run/systemd/resolve/stub-resolv.conf $C/etc/resolv.conf

mksquashfs $C $I/casper/filesystem.squashfs -comp xz -b 1M -noappend \
  -e boot/vmlinuz-$KV -e boot/initrd.img-$KV

mkdir -p $I/boot/grub/themes/virtualschool && cp branding/grub-theme/* $I/boot/grub/themes/virtualschool/
cat > $I/boot/grub/grub.cfg <<'EOF'
set default=0
set timeout=8
insmod all_video
loadfont unicode
insmod png
insmod gfxterm
set gfxmode=1024x768,auto
terminal_output gfxterm
set theme=/boot/grub/themes/virtualschool/theme.txt

menuentry "Virtualschool OS starten" {
  linux /casper/vmlinuz boot=casper quiet splash locale=de_AT.UTF-8 keyboard-configuration/layoutcode=at ---
  initrd /casper/initrd
}
menuentry "Virtualschool OS starten (sicherer Grafikmodus)" {
  linux /casper/vmlinuz boot=casper nomodeset locale=de_AT.UTF-8 ---
  initrd /casper/initrd
}
menuentry "Virtualschool OS in den RAM laden (USB abziehbar)" {
  linux /casper/vmlinuz boot=casper toram quiet splash locale=de_AT.UTF-8 ---
  initrd /casper/initrd
}
EOF

(cd $I && find . -type f ! -name md5sum.txt -print0 | xargs -0 md5sum > md5sum.txt)
grub-mkrescue -o $OUT $I -- -volid VIRTUALSCHOOL_OS
(cd out && sha256sum "$(basename $OUT)" > "$(basename $OUT).sha256")
ls -lh $OUT
