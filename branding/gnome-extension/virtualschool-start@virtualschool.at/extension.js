// Virtualschool Start: ersetzt den Aktivitäten-Knopf oben links durch Logo + „Start“.
// Klick (oder Enter/Leertaste) öffnet bzw. schließt die Übersicht wie bisher.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const LOGO = '/usr/share/virtualschool/virtualschool-mark-weiss.svg';

const StartButton = GObject.registerClass(
class StartButton extends PanelMenu.Button {
    _init() {
        super._init(0.0, 'Start', true);
        this.add_style_class_name('vs-start');
        this.accessible_name = 'Start';

        const box = new St.BoxLayout({
            style_class: 'vs-start-box',
            y_align: Clutter.ActorAlign.CENTER,
        });
        box.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(LOGO),
            style_class: 'vs-start-icon',
            y_align: Clutter.ActorAlign.CENTER,
        }));
        box.add_child(new St.Label({
            text: 'Start',
            style_class: 'vs-start-label',
            y_align: Clutter.ActorAlign.CENTER,
        }));
        this.add_child(box);

        this._showingId = Main.overview.connect('showing',
            () => this.add_style_pseudo_class('checked'));
        this._hidingId = Main.overview.connect('hiding',
            () => this.remove_style_pseudo_class('checked'));
        this.connect('destroy', () => {
            Main.overview.disconnect(this._showingId);
            Main.overview.disconnect(this._hidingId);
        });
    }

    vfunc_event(event) {
        const type = event.type();
        if (type === Clutter.EventType.BUTTON_RELEASE || type === Clutter.EventType.TOUCH_END) {
            if (Main.overview.shouldToggleByCornerOrButton())
                Main.overview.toggle();
            return Clutter.EVENT_STOP;
        }
        if (type === Clutter.EventType.KEY_RELEASE) {
            const key = event.get_key_symbol();
            if (key === Clutter.KEY_Return || key === Clutter.KEY_KP_Enter || key === Clutter.KEY_space) {
                Main.overview.toggle();
                return Clutter.EVENT_STOP;
            }
        }
        return Clutter.EVENT_PROPAGATE;
    }
});

export default class VirtualschoolStart extends Extension {
    enable() {
        this._button = new StartButton();
        Main.panel.addToStatusArea('virtualschool-start', this._button, 0, 'left');
        Main.panel.statusArea.activities?.container.hide();
    }

    disable() {
        Main.panel.statusArea.activities?.container.show();
        this._button?.destroy();
        this._button = null;
    }
}
