#!/usr/bin/env python3
"""Erzeugt die Branding-Bilder von Virtualschool OS aus branding/quelle (einmalig, Ergebnis liegt im Repo).

Quelle: Logo, Bildmarke, Hintergrundbild und Schriften der ServerApp Web (Repo serverapp-web-app, wwwroot).
Braucht: python3-playwright mit Chromium (oder Google Chrome), Pillow.
Aufruf:  python3 scripts/branding-render.py
"""
import pathlib
from PIL import Image
from playwright.sync_api import sync_playwright

WURZEL = pathlib.Path(__file__).resolve().parent.parent
Q = WURZEL / "branding" / "quelle"
B = WURZEL / "branding"


def seite(browser, art, breite, hoehe, ziel, transparent=False):
    p = browser.new_page(viewport={"width": breite, "height": hoehe})
    p.goto((Q / "branding.html").as_uri() + f"?art={art}")
    p.evaluate("document.fonts.ready")
    p.wait_for_timeout(300)
    p.screenshot(path=str(ziel), omit_background=transparent)
    p.close()


def svg_png(browser, svg, groesse, ziel):
    p = browser.new_page(viewport={"width": groesse, "height": groesse})
    # über die Vorlage laden, damit die Datei aus branding/quelle gelesen werden darf
    p.goto((Q / "branding.html").as_uri() + "?art=leer")
    p.evaluate("""([svg, g]) => { document.documentElement.className = 'gdm';
        document.body.innerHTML = `<img src="${svg}" style="position:fixed;left:0;top:0;width:${g}px;height:${g}px">`;
        return new Promise(r => { const i = document.querySelector('img'); i.complete ? r() : i.onload = r; }); }""", [svg, groesse])
    p.wait_for_timeout(100)
    p.screenshot(path=str(ziel), omit_background=True)
    p.close()


def zuschneiden(pfad):
    """Durchsichtigen Rand entfernen (GDM-Logo)."""
    im = Image.open(pfad)
    im.crop(im.getbbox()).save(pfad)


with sync_playwright() as pw:
    try:
        browser = pw.chromium.launch()
    except Exception:
        browser = pw.chromium.launch(channel="chrome")
    seite(browser, "hintergrund", 2560, 1440, B / "wallpaper.png")
    seite(browser, "grub", 1024, 768, B / "grub-bg.png")
    seite(browser, "gdm", 420, 90, B / "logo-gdm.png", transparent=True)
    zuschneiden(B / "logo-gdm.png")
    # Programmsymbol (wie favicon.svg der ServerApp Web) und Bildmarke weiß für den Bootsplash
    for g in (64, 256):
        svg_png(browser, "favicon.svg", g, B / f"logo-{g}.png")
    svg_png(browser, "virtualschool-mark-weiss.svg", 160, B / "logo-160.png")
    browser.close()

# Bilder ohne Durchsichtigkeit: kleiner als PNG mit Alphakanal
for n in ("wallpaper.png", "grub-bg.png"):
    Image.open(B / n).convert("RGB").save(B / n, optimize=True)
Image.open(B / "grub-bg.png").save(B / "grub-theme" / "background.png", optimize=True)
print("fertig")
