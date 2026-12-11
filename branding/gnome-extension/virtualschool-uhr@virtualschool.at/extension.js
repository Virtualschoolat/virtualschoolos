// Virtualschool Uhr: Uhrzeit und Datum unten links auf dem Hintergrund (unter den Fenstern).
import GLib from 'gi://GLib';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const GRUEN = '#99BF39';

export default class VirtualschoolUhr extends Extension {
    enable() {
        this._box = new St.BoxLayout({vertical: true, style_class: 'vs-uhr', reactive: false});
        this._zeit = new St.Label({style_class: 'vs-uhr-zeit'});
        this._datum = new St.Label({style_class: 'vs-uhr-datum'});
        this._box.add_child(this._zeit);
        this._box.add_child(this._datum);

        // Hintergrundebene: über dem Bild, unter Fenstern und Desktop-Symbolen
        Main.layoutManager._backgroundGroup.add_child(this._box);

        this._box.connect('notify::height', () => this._platzieren());
        this._monitorsId = Main.layoutManager.connect('monitors-changed', () => this._platzieren());

        this._zuletzt = null;
        this._aktualisieren();
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 1, () => {
            this._aktualisieren();
            return GLib.SOURCE_CONTINUE;
        });
    }

    _aktualisieren() {
        const jetzt = GLib.DateTime.new_now_local();
        const hm = jetzt.format('%H:%M');
        if (hm === this._zuletzt)
            return;
        this._zuletzt = hm;
        const [h, m] = hm.split(':');
        this._zeit.clutter_text.set_markup(`${h}<span foreground="${GRUEN}">:</span>${m}`);
        this._datum.text = jetzt.format('%A, %-d. %B %Y');
        this._platzieren();
    }

    _platzieren() {
        const mon = Main.layoutManager.primaryMonitor;
        if (!mon || !this._box)
            return;
        const [, hoehe] = this._box.get_preferred_height(-1);
        this._box.set_position(
            Math.round(mon.x + mon.width * 0.042),
            Math.round(mon.y + mon.height - hoehe - mon.height * 0.07));
    }

    disable() {
        if (this._timer) {
            GLib.source_remove(this._timer);
            this._timer = 0;
        }
        if (this._monitorsId) {
            Main.layoutManager.disconnect(this._monitorsId);
            this._monitorsId = 0;
        }
        this._box?.destroy();
        this._box = this._zeit = this._datum = null;
    }
}
