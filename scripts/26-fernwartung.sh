#!/bin/bash
# Läuft IM chroot: Virtualschool Fernwartung (Linux-Agent) und Xorg als Sitzung.
# Erwartet das Agent-Paket unter /tmp/pakete/vs-agent_*.deb (Pipeline „Linux“ im Repo fernwartung).
set -e
export DEBIAN_FRONTEND=noninteractive

# Fernwartung braucht Xorg: unter Wayland ist kein unbeaufsichtigter Zugriff möglich
mkdir -p /etc/gdm3
if [ -f /etc/gdm3/custom.conf ] && grep -q '^\[daemon\]' /etc/gdm3/custom.conf; then
  sed -i '/^#\?WaylandEnable=/d' /etc/gdm3/custom.conf
  sed -i 's/^\[daemon\]/[daemon]\nWaylandEnable=false/' /etc/gdm3/custom.conf
else
  printf '[daemon]\nWaylandEnable=false\n' >> /etc/gdm3/custom.conf
fi

# Schrift für das Banner „Fernzugriff aktiv“
apt-get install -y --no-install-recommends xfonts-base

deb=$(ls /tmp/pakete/vs-agent_*.deb 2>/dev/null | sort -V | tail -1 || true)
if [ -n "$deb" ]; then
  apt-get install -y "$deb"
  # Dienst ist aktiviert, startet aber erst, wenn die Schule /etc/virtualschool/agent.toml ablegt
else
  echo "Hinweis: kein vs-agent_*.deb unter /tmp/pakete – Fernwartung wird nicht installiert"
fi
apt-get clean
