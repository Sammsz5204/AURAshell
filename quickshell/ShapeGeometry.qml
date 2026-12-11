pragma Singleton
import QtQuick
import M3Shapes

Item {
    id: store
    visible: false
    // A lazily created, retained native path per catalog entry. Cache normalized measurements,
    // independent of the widget's pixel size, palette, clock, and weather data.
    readonly property var profiles: new Map()
    readonly property var fits: new Map()
    readonly property Component factory: Component {
        MaterialShape {
            width: 256
            height: 256
            visible: false
            animationDuration: 0
        }
    }
    function profile(name) {
        if (profiles.has(name))
            return profiles.get(name);
        const probe = factory.createObject(store, {
            shape: MaterialShape[name]
        });
        if (name === "Custom")
            probe.customShape = probe.squircle(4, 64);
        const rays = [];
        for (let i = 0; i < 180; ++i)
            rays.push(probe.distanceAtAngle(i * 2) / 256);
        const result = {
            probe,
            rays,
            radius: Math.max(.01, Math.min(...rays) - .012)
        };
        profiles.set(name, result);
        return result;
    }
    function fit(name, angle, ratio) {
        ratio = Math.max(.35, Math.min(4, Math.round(ratio * 50) / 50));
        const key = name + "/" + angle + "/" + ratio;
        if (fits.has(key))
            return fits.get(key);
        const p = profile(name), rad = angle * Math.PI / 180;
        const c = Math.cos(rad), s = Math.sin(rad);
        let bx = 0, by = 0;
        for (let i = 0; i < p.rays.length; ++i) {
            const a = i * Math.PI / 90 + rad;
            bx = Math.max(bx, Math.abs(Math.sin(a)) * p.rays[i]);
            by = Math.max(by, Math.abs(Math.cos(a)) * p.rays[i]);
        }
        // Test all four edges in native path coordinates, including concave cutouts.
        function inside(x, y) {
            return p.probe.contains(Qt.point(128 + 256 * (c * x + s * y), 128 + 256 * (-s * x + c * y)));
        }
        function fitsRect(h) {
            const w = h * ratio;
            for (let i = 0; i <= 20; ++i) {
                const t = i / 10 - 1;
                if (!inside(w * t, h) || !inside(w * t, -h) || !inside(w, h * t) || !inside(-w, h * t))
                    return false;
            }
            return true;
        }
        let lo = 0, hi = Math.min(by, bx / ratio);
        for (let i = 0; i < 9; ++i) {
            const mid = (lo + hi) / 2;
            if (fitsRect(mid))
                lo = mid;
            else
                hi = mid;
        }
        const result = {
            bx: 2 * bx + .025,
            by: 2 * by + .025,
            w: 2 * lo * ratio * .96,
            h: 2 * lo * .96,
            radius: p.radius,
            rays: p.rays
        };
        if (fits.size >= 512)
            fits.clear();
        fits.set(key, result);
        return result;
    }
}
