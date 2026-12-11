pragma Singleton
import QtQuick
import "LockLayout.js" as Layouts

LayoutLibrary {
    filename: "lock-layouts.json"
    normalize: Layouts.clean
    fallbackLayout: () => {
        const fallback = Layouts.preset(0);
        if (Appearance.data.clockStyle !== undefined) {
            fallback.modules[0].style = [2, 0, 1][Appearance.clockStyle];
            fallback.modules[0].scale = [.8, 1, 1.2][Appearance.clockSize];
        }
        return fallback;
    }
}
