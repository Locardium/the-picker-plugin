// Suggests wheel percentages from the color wheel of the fixtures in a group. Suggestions stay editable.
const wheelMatch = (() => {
    const maxDistance = 30;
    // Names a wheel slot may use for each default column, best first. The column's own name always comes first.
    const synonyms = {
        white: ['open', 'open white', 'no color'],
        orange: ['amber', 'dark orange'],
        yellow: ['light yellow'],
        green: ['dark green', 'deep green'],
        'sea green': ['turquoise', 'aquamarine', 'light green'],
        cyan: ['light blue', 'aqua', 'turquoise'],
        lavender: ['light blue', 'sky blue'],
        blue: ['dark blue', 'deep blue'],
        violet: ['purple', 'uv', 'congo blue', 'indigo'],
        pink: ['light pink', 'rose'],
    };

    // Temperature filters look like pale yellow or blue; only a column with the same name may use them.
    const isCorrection = name => /\bct[obp]?\b|\d{4} ?k\b/i.test(name);

    const normalize = name => name.toLowerCase().replace(/[_-]+/g, ' ').replace(/\s+/g, ' ').trim();

    function lab([red, green, blue]) {
        const [r, g, b] = [red, green, blue].map(value => value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4);
        const [x, y, z] = [(0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505, 0.2126 * r + 0.7152 * g + 0.0722 * b, (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089]
            .map(value => value > 0.008856 ? Math.cbrt(value) : 7.787 * value + 16 / 116);
        return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
    }

    const distance = (color, slot) => Math.hypot(...lab(color.rgb.map(value => value / 100)).map((value, index) => value - lab(slot.rgb.map(part => part / 255))[index]));

    // One slot per column: exact names, then the closest color, then other names for the same color.
    function match(colors, slots) {
        const values = colors.map(() => -1), used = new Set();
        const take = (column, slot) => { values[column] = slot.value; used.add(slot); };
        const free = () => slots.filter(slot => !used.has(slot));
        const byName = (column, names) => {
            const slot = names.map(name => free().find(item => normalize(item.name) === name)).find(Boolean);
            if (slot) take(column, slot);
        };
        colors.forEach((color, column) => byName(column, [normalize(color.name)]));
        const white = colors.findIndex(color => normalize(color.name) === 'white');
        if (white >= 0 && values[white] < 0) byName(white, synonyms.white);
        const pairs = colors.flatMap((color, column) => values[column] >= 0 ? [] : free().filter(slot => slot.rgb && !isCorrection(slot.name))
            .map(slot => ({column, slot, distance: distance(color, slot)}))).filter(pair => pair.distance <= maxDistance);
        for (const {column, slot} of pairs.sort((a, b) => a.distance - b.distance)) {
            if (values[column] < 0 && !used.has(slot)) take(column, slot);
        }
        colors.forEach((color, column) => { if (values[column] < 0) byName(column, synonyms[normalize(color.name)] || []); });
        return values;
    }

    // What is known about a group's fixtures: usable wheels, or the reason there is none.
    function inspect(id) {
        const ids = session.wheels?.groups.find(item => item.group === id)?.types || [];
        const types = ids.map(type => session.wheels.types.find(item => item.id === type)).filter(Boolean);
        const none = reason => ({wheels: [], mixes: false, reason});
        if (!types.length || types.some(type => !type.known)) return none('The fixture types of this group could not be read.');
        if (types.every(type => !type.wheels.length)) return none('The fixtures in this group have no color wheel.');
        // One percentage per color drives the whole row, so every fixture type must share the same wheel.
        const layout = type => JSON.stringify(type.wheels.map(wheel => [wheel.attribute, wheel.slots.map(slot => [normalize(slot.name), slot.value])]));
        if (types.some(type => layout(type) !== layout(types[0]))) return none('This group mixes fixture types with different color wheels. Use Color presets for it.');
        return {wheels: types[0].wheels, mixes: types.some(type => type.mixes), fixture: types[0].name, reason: null};
    }

    // The wheel that covers most columns, or null when no slot could be recognized.
    function suggest(id) {
        const options = inspect(id).wheels.map(wheel => ({attribute: wheel.attribute, values: match(state.colors, wheel.slots)}))
            .map(option => ({...option, count: option.values.filter(value => value >= 0).length}));
        const best = options.sort((a, b) => b.count - a.count)[0];
        return best?.count ? best : null;
    }

    function fill(row, suggestion) {
        setSource(row, 'wheel');
        row.wheelAttribute = suggestion.attribute;
        row.wheelValues = suggestion.values;
    }

    // New rows only. Fixtures that also mix colors keep RGB, which reaches every column; RGB does nothing
    // on a wheel-only fixture, so those become wheel rows even when no slot was recognized.
    function applyDefault(row) {
        const {wheels, mixes} = inspect(row.group);
        if (!wheels.length || mixes) return;
        fill(row, suggest(row.group) || {attribute: wheels[0].attribute, values: state.colors.map(() => -1)});
    }

    function slots(row) {
        return inspect(row.group).wheels.find(wheel => wheel.attribute === row.wheelAttribute)?.slots || [];
    }

    return {match, inspect, suggest, fill, applyDefault, slots};
})();
