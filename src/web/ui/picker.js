const picker = (() => {
    const color = {h: 36, s: 1, v: 1};
    const clamp = value => Math.max(0, Math.min(1, value));
    let nodes, observer = null, frame = 0, dragging = false, bounds = null, width = 0, height = 0, paintedHue = null;
    const value = (node, next) => { if (node.value !== String(next)) node.value = String(next); };
    function bytes() {
        const chroma = color.v * color.s;
        const second = chroma * (1 - Math.abs(color.h / 60 % 2 - 1));
        const offset = color.v - chroma;
        const sectors = [[chroma, second, 0], [second, chroma, 0], [0, chroma, second],
            [0, second, chroma], [second, 0, chroma], [chroma, 0, second]];
        return sectors[Math.floor(color.h / 60) % 6].map(value => Math.round((value + offset) * 255));
    }
    function paint() {
        const rgb = bytes();
        const hex = '#' + rgb.map(value => value.toString(16).padStart(2, '0')).join('');
        value(nodes.hex, hex);
        nodes.hex.removeAttribute('aria-invalid');
        value(nodes.hue, Math.round(color.h));
        if (paintedHue !== color.h) {
            nodes.plane.style.setProperty('--picker-hue', color.h);
            paintedHue = color.h;
        }
        if (width && height) {
            const x = 7 + color.s * Math.max(0, width - 14);
            const y = 7 + (1 - color.v) * Math.max(0, height - 14);
            nodes.point.style.transform = `translate3d(${x}px,${y}px,0) translate(-50%,-50%)`;
        }
        nodes.plane.setAttribute('aria-label', `Saturation ${Math.round(color.s * 100)} percent, brightness ${Math.round(color.v * 100)} percent. Use arrow keys.`);
        nodes.sample.style.background = hex;
        rgb.forEach((channel, index) => value(nodes.rgb[index], channel));
        if ($('#color-dialog')?.open) draft.schedule();
    }
    function schedule() {
        if (!frame) frame = requestAnimationFrame(() => { frame = 0; paint(); });
    }
    function flush() {
        if (frame) cancelAnimationFrame(frame);
        frame = 0;
        paint();
    }
    function measure() {
        bounds = nodes.plane.getBoundingClientRect();
        width = bounds.width; height = bounds.height;
    }
    function setHex(hex) {
        if (!/^#[0-9a-f]{6}$/i.test(hex)) {
            nodes.hex.setAttribute('aria-invalid', 'true');
            return false;
        }
        const [red, green, blue] = [1, 3, 5].map(index => parseInt(hex.slice(index, index + 2), 16) / 255);
        const high = Math.max(red, green, blue), low = Math.min(red, green, blue), delta = high - low;
        color.v = high;
        color.s = high ? delta / high : 0;
        if (delta) {
            const sector = high === red ? (green - blue) / delta : high === green ? 2 + (blue - red) / delta : 4 + (red - green) / delta;
            color.h = ((sector * 60) % 360 + 360) % 360;
        }
        flush();
        return true;
    }
    function point(event) {
        if (!bounds) measure();
        if (!bounds.width || !bounds.height) return;
        color.s = clamp((event.clientX - bounds.left) / bounds.width);
        color.v = 1 - clamp((event.clientY - bounds.top) / bounds.height);
        schedule();
    }
    function initialize() {
        nodes = {plane: $('#color-plane'), point: $('#color-point'), hue: $('#color-hue'), hex: $('#new-color-rgb'),
            sample: $('#color-sample'), rgb: ['red', 'green', 'blue'].map(name => $('#color-' + name))};
        const plane = nodes.plane;
        plane.onpointerdown = event => {
            if (event.button !== 0) return;
            event.preventDefault();
            dragging = true;
            measure();
            plane.setPointerCapture?.(event.pointerId);
            point(event);
        };
        plane.onpointermove = event => { if (dragging && (event.buttons & 1)) point(event); };
        plane.onpointerup = event => {
            if (!dragging) return;
            point(event); dragging = false; flush(); bounds = null;
        };
        plane.onpointercancel = () => { dragging = false; flush(); bounds = null; };
        plane.onkeydown = event => {
            const step = event.shiftKey ? .1 : .01;
            if (event.key === 'ArrowLeft') color.s = clamp(color.s - step);
            else if (event.key === 'ArrowRight') color.s = clamp(color.s + step);
            else if (event.key === 'ArrowUp') color.v = clamp(color.v + step);
            else if (event.key === 'ArrowDown') color.v = clamp(color.v - step);
            else return;
            event.preventDefault();flush();
        };
        nodes.hue.oninput = () => { color.h = Math.max(0, Math.min(360, Number(nodes.hue.value)));schedule(); };
        nodes.hue.onchange = flush;
        $('#new-color-rgb').oninput = () => setHex($('#new-color-rgb').value);
        for (const name of ['red', 'green', 'blue']) {
            $('#color-' + name).oninput = () => {
                const values = ['red', 'green', 'blue'].map(channel => Number($('#color-' + channel).value));
                if (values.every(value => Number.isInteger(value) && value >= 0 && value <= 255)) {
                    setHex('#' + values.map(value => value.toString(16).padStart(2, '0')).join(''));
                }
            };
        }
        setHex($('#new-color-rgb').value);
        if (typeof ResizeObserver !== 'undefined') {
            observer = new ResizeObserver(entries => {
                const size = entries[0].contentRect;
                if (size.width && size.height) { width = size.width;height = size.height;bounds = null;schedule(); }
            }).observe(plane);
        }
    }
    function open(hex) { measure(); setHex(hex); }
    return {initialize, setHex, open};
})();
