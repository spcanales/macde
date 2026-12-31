import Clutter from 'gi://Clutter';
import Pango from 'gi://Pango';
import Shell from 'gi://Shell';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

export default class MacDEPanel extends Extension {
    enable() {
        const panel = Main.panel;
        const clock = panel.statusArea.dateMenu?.container;
        const right = panel.statusArea.quickSettings?.container.get_parent();
        const left = panel.statusArea.activities?.container.get_parent();
        if (!clock?.get_parent() || !right || !left)
            return;

        this._clock = clock;
        // Hide only the panel button, not the input source manager.
        this._keyboard = panel.statusArea.keyboard?.container;
        if (this._keyboard) {
            this._keyboardVisible = this._keyboard.visible;
            this._keyboardSignal = this._keyboard.connect('notify::visible', actor => {
                if (actor.visible)
                    actor.hide();
            });
            this._keyboard.hide();
        }
        this._home = clock.get_parent();
        this._index = this._home.get_children().indexOf(clock);
        this._home.remove_child(clock);
        right.add_child(clock);
        this._alignment = Main.messageTray.bannerAlignment;
        Main.messageTray.bannerAlignment = Clutter.ActorAlign.END;

        this._label = new St.Label({
            style_class: 'macde-focus',
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._label.clutter_text.ellipsize = Pango.EllipsizeMode.END;
        left.add_child(this._label);
        this._tracker = Shell.WindowTracker.get_default();
        const update = () => {
            const app = this._tracker.focus_app;
            this._label.text = app?.get_name() || '';
            this._label.visible = !!app && !Main.overview.visible;
        };
        this._tracker.connectObject('notify::focus-app', update, this._label);
        Main.overview.connectObject('showing', update, 'hidden', update, this._label);
        update();
        panel.add_style_class_name('macde-panel');

        // Keep Shell's native easing and respect reduced motion and custom speeds.
        const settings = St.Settings.get();
        if (settings.slow_down_factor === 1) {
            this._speed = 0.88;
            settings.slow_down_factor = this._speed;
        }
    }

    disable() {
        if (!this._clock)
            return;
        Main.panel.remove_style_class_name('macde-panel');
        if (this._keyboard) {
            this._keyboard.disconnect(this._keyboardSignal);
            this._keyboard.visible = this._keyboardVisible;
            this._keyboard = null;
        }
        this._label.destroy();
        this._label = this._tracker = null;
        const settings = St.Settings.get();
        if (this._speed && Math.abs(settings.slow_down_factor - this._speed) < 0.001)
            settings.slow_down_factor = 1;
        this._speed = null;
        this._clock.get_parent()?.remove_child(this._clock);
        this._home.insert_child_at_index(this._clock, this._index);
        Main.messageTray.bannerAlignment = this._alignment;
        this._home = this._clock = null;
    }
}
