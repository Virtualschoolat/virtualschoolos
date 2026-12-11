#!/bin/bash
# Läuft IM chroot: installiert Kernel, Live-System, GNOME, Wine, Deutsch (AT)
set -e
export DEBIAN_FRONTEND=noninteractive LC_ALL=C

cat > /etc/apt/sources.list <<'EOF'
deb http://archive.ubuntu.com/ubuntu noble main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu noble-updates main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu noble-security main restricted universe multiverse
EOF

# Keine Dienste im chroot starten
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod +x /usr/sbin/policy-rc.d

# Kein snapd (funktioniert im Live-Build nicht sauber, für Schulen unnötig)
cat > /etc/apt/preferences.d/no-snap.pref <<'EOF'
Package: snapd
Pin: release a=*
Pin-Priority: -10
EOF

dpkg --add-architecture i386
echo 'Acquire::Retries "5";' > /etc/apt/apt.conf.d/80retries
for i in 1 2 3 4 5 6; do apt-get update && ! apt-get update 2>&1 | grep -q '^E:' && break; sleep 30; done
apt-get -y upgrade

echo "virtualschool" > /etc/hostname

# resolv.conf des Build-Hosts sichern: systemd-resolved ersetzt sie bei der Installation durch einen Symlink
cp -L /etc/resolv.conf /tmp/resolv.conf.build

apt-get install -y --no-install-recommends \
  linux-generic casper initramfs-tools systemd-sysv dbus-user-session \
  sudo locales tzdata keyboard-configuration console-setup kbd \
  network-manager systemd-resolved wpasupplicant iw linux-firmware intel-microcode amd64-microcode \
  gdm3 gnome-shell gnome-session gnome-shell-extension-appindicator gnome-shell-extension-desktop-icons-ng \
  gnome-terminal nautilus gnome-control-center gnome-settings-daemon gnome-text-editor \
  gnome-system-monitor gnome-disk-utility gnome-calculator eog evince file-roller \
  network-manager-gnome xdg-user-dirs xdg-user-dirs-gtk xdg-utils xwayland \
  libgl1-mesa-dri mesa-vulkan-drivers pipewire-audio wireplumber pulseaudio-utils \
  fonts-noto-core fonts-noto-color-emoji fonts-dejavu fonts-liberation2 fonts-liberation \
  plymouth plymouth-label plymouth-theme-spinner \
  libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-gtk3 libreoffice-l10n-de \
  cups system-config-printer \
  language-pack-de language-pack-gnome-de hunspell-de-at hyphen-de \
  wine wine64 wine32:i386 winetricks cabextract unzip p7zip-full zenity \
  bash-completion nano less ca-certificates curl iputils-ping iproute2 \
  spice-vdagent xserver-xorg-core xserver-xorg-video-all xserver-xorg-input-all gnome-keyring libpam-gnome-keyring

# Sprache/Zeit/Tastatur: Österreich
sed -i 's/^# *de_AT.UTF-8/de_AT.UTF-8/; s/^# *en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
printf 'LANG=de_AT.UTF-8\nLANGUAGE=de_AT:de\n' > /etc/default/locale
ln -sf /usr/share/zoneinfo/Europe/Vienna /etc/localtime; echo Europe/Vienna > /etc/timezone
cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="at"
XKBVARIANT="nodeadkeys"
XKBOPTIONS=""
BACKSPACE="guess"
EOF

# Während des Builds weiter die DNS-Server des Build-Hosts verwenden
# (der Symlink auf den Stub wird erst in 30-iso.sh gesetzt)
rm -f /etc/resolv.conf && cp /tmp/resolv.conf.build /etc/resolv.conf

# NetworkManager verwaltet alle Geräte
mkdir -p /etc/NetworkManager/conf.d
printf '[keyfile]\nunmanaged-devices=none\n' > /etc/NetworkManager/conf.d/10-globally-managed-devices.conf

apt-get clean
rm -f /usr/sbin/policy-rc.d
