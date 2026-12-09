#!/bin/bash
# Läuft IM chroot nach 10-packages.sh: Firefox (Mozilla-APT, ohne Snap) und WordCraft (natives .deb)
set -e
export DEBIAN_FRONTEND=noninteractive LC_ALL=C

apt-get install -y --no-install-recommends gnupg curl ca-certificates

# --- Firefox aus dem offiziellen Mozilla-APT-Repo ---
# Ubuntus "firefox" ist nur ein Snap-Platzhalter, daher Mozilla-Paket mit Vorrang
MOZ_FP=35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
FP=$(GNUPGHOME=$(mktemp -d) gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc 2>/dev/null \
     | awk '/^pub/{getline; gsub(/ /,""); print; exit}')
[ "$FP" = "$MOZ_FP" ] || { echo "Mozilla-Schlüssel: Fingerabdruck stimmt nicht ($FP)"; exit 1; }
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" \
  > /etc/apt/sources.list.d/mozilla.list
cat > /etc/apt/preferences.d/mozilla <<'EOF'
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF
apt-get update
apt-get install -y firefox firefox-l10n-de

# Richtlinien: kein Standardbrowser-Dialog, keine Telemetrie, Sprache Deutsch
mkdir -p /etc/firefox/policies
cat > /etc/firefox/policies/policies.json <<'EOF'
{
  "policies": {
    "DontCheckDefaultBrowser": true,
    "DisableTelemetry": true,
    "DisableFirefoxStudies": true,
    "OverrideFirstRunPage": "",
    "RequestedLocales": ["de"]
  }
}
EOF
# Standardbrowser systemweit
cat > /etc/xdg/mimeapps.list <<'EOF'
[Default Applications]
x-scheme-handler/http=firefox.desktop
x-scheme-handler/https=firefox.desktop
text/html=firefox.desktop
application/vnd.openxmlformats-officedocument.wordprocessingml.document=ai.storyteller.wordcraft.desktop
EOF

# --- WordCraft (Textverarbeitung, natives Linux-Paket, kein Wine nötig) ---
WC_VER=0.18.1
WC_SHA=9b557161ded7b5973112c8c21f600fe0b0110c1a4d3151184485733c96f87e19
WC_DEB=wordcraft-${WC_VER}-linux-x86_64.deb
curl -fsSL -o /tmp/$WC_DEB https://github.com/storytold/wordcraft/releases/download/v${WC_VER}/$WC_DEB
echo "$WC_SHA  /tmp/$WC_DEB" | sha256sum -c -
apt-get install -y /tmp/$WC_DEB
rm -f /tmp/$WC_DEB

apt-get clean
