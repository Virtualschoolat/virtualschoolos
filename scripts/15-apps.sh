#!/bin/bash
# Läuft IM chroot nach 10-packages.sh: Firefox (Mozilla-APT, ohne Snap), Microsoft Edge, Google Chrome, Teams, Outlook und Copilot (Web-App), Evolution,
# WordCraft (natives .deb) und Medienbearbeitung (GIMP, Shotcut, Audacity)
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

# --- Microsoft Edge aus dem offiziellen Microsoft-APT-Repo ---
MS_FP=BC528686B50D79E339D3721CEB3E94ADBE1229CF
curl -fsSL https://packages.microsoft.com/keys/microsoft.asc -o /tmp/microsoft.asc
FP=$(GNUPGHOME=$(mktemp -d) gpg -n -q --import --import-options import-show /tmp/microsoft.asc 2>/dev/null \
     | awk '/^pub/{getline; gsub(/ /,""); print; exit}')
[ "$FP" = "$MS_FP" ] || { echo "Microsoft-Schlüssel: Fingerabdruck stimmt nicht ($FP)"; exit 1; }
gpg --dearmor < /tmp/microsoft.asc > /usr/share/keyrings/microsoft-edge.gpg
rm -f /tmp/microsoft.asc
# Dateiname wie vom Edge-Paket selbst verwendet, damit es keine doppelte Quelle anlegt
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/microsoft-edge.gpg] https://packages.microsoft.com/repos/edge stable main" \
  > /etc/apt/sources.list.d/microsoft-edge.list
apt-get update
apt-get install -y microsoft-edge-stable
mkdir -p /etc/opt/edge/policies/managed
cat > /etc/opt/edge/policies/managed/virtualschool.json <<'EOF'
{
  "HideFirstRunExperience": true,
  "DefaultBrowserSettingEnabled": false,
  "ApplicationLocaleValue": "de"
}
EOF

# --- Google Chrome aus dem offiziellen Google-APT-Repo ---
# Nur den Google-Signaturschlüssel (Linux Packages Signing Authority) übernehmen, nichts sonst aus der Datei
GOOGLE_FP=EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796
G=$(mktemp -d)
curl -fsSL https://dl.google.com/linux/linux_signing_key.pub -o $G/key.pub
GNUPGHOME=$G gpg -q --import $G/key.pub 2>/dev/null
GNUPGHOME=$G gpg --list-keys --with-colons $GOOGLE_FP | grep -q "^fpr:::::::::$GOOGLE_FP:" \
  || { echo "Google-Schlüssel $GOOGLE_FP nicht in linux_signing_key.pub"; exit 1; }
GNUPGHOME=$G gpg --export $GOOGLE_FP > /usr/share/keyrings/google-chrome.gpg
rm -rf $G
# Das Chrome-Paket soll die Quelle nicht selbst (ohne signed-by) neu anlegen
printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' > /etc/default/google-chrome
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main" \
  > /etc/apt/sources.list.d/google-chrome.list
apt-get update
apt-get install -y google-chrome-stable
mkdir -p /etc/opt/chrome/policies/managed
cat > /etc/opt/chrome/policies/managed/virtualschool.json <<'EOF'
{
  "DefaultBrowserSettingEnabled": false,
  "MetricsReportingEnabled": false,
  "PromotionalTabsEnabled": false
}
EOF

# --- Microsoft Teams: für Linux gibt es nur die Web-App, Start als eigenes Fenster über Edge ---
cat > /usr/share/applications/vs-teams.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Microsoft Teams
Comment=Teams als Web-App (in Microsoft Edge)
Exec=microsoft-edge-stable --app=https://teams.microsoft.com/ --class=vs-teams
Icon=microsoft-edge
StartupWMClass=vs-teams
Terminal=false
Categories=Network;Chat;Office;
Keywords=Teams;Microsoft;Besprechung;Chat;Unterricht;
EOF

# --- Microsoft 365 Copilot Chat: für Linux nur als Web-App, Start als eigenes Fenster über Edge ---
cat > /usr/share/applications/vs-copilot.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Microsoft Copilot
Comment=Microsoft 365 Copilot Chat als Web-App (in Microsoft Edge, Anmeldung mit dem Schulkonto)
Exec=microsoft-edge-stable --app=https://m365.cloud.microsoft/chat --class=vs-copilot
Icon=microsoft-edge
StartupWMClass=vs-copilot
Terminal=false
Categories=Network;Office;
Keywords=Copilot;KI;Microsoft;Chat;
EOF

# --- Mail: Evolution mit Exchange/Microsoft 365 (EWS, Anmeldung per OAuth2), dazu Outlook als Web-App ---
apt-get install -y --no-install-recommends evolution evolution-ews evolution-plugins
cat > /usr/share/applications/vs-outlook.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Outlook (Web)
Comment=Outlook im Web als eigenes Fenster (in Microsoft Edge)
Exec=microsoft-edge-stable --app=https://outlook.office.com/mail/ --class=vs-outlook
Icon=microsoft-edge
StartupWMClass=vs-outlook
Terminal=false
Categories=Network;Email;Office;
Keywords=Outlook;Mail;E-Mail;Microsoft;
EOF

# --- Medienbearbeitung: Bilder, Video, Audio ---
apt-get install -y --no-install-recommends gimp gimp-help-de shotcut audacity ffmpeg

# --- WordCraft (Textverarbeitung, natives Linux-Paket, kein Wine nötig) ---
WC_VER=0.18.1
WC_SHA=9b557161ded7b5973112c8c21f600fe0b0110c1a4d3151184485733c96f87e19
WC_DEB=wordcraft-${WC_VER}-linux-x86_64.deb
curl -fsSL -o /tmp/$WC_DEB https://github.com/storytold/wordcraft/releases/download/v${WC_VER}/$WC_DEB
echo "$WC_SHA  /tmp/$WC_DEB" | sha256sum -c -
apt-get install -y /tmp/$WC_DEB
rm -f /tmp/$WC_DEB

apt-get clean
