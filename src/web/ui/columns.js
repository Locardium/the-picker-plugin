const columns = (() => {
    let draggingKey = null, pendingRemovalKey = null;

    const css = color => `rgb(${color.rgb.map(value => Math.round(value * 2.55)).join(',')})`;

    // The column the Colors step inspector is showing; falls back to the first one.
    function selected() {
        let color = state.colors.find(item => item.key === state.selectedColor);
        if (!color) {
            color = state.colors[0];
            state.selectedColor = color?.key ?? null;
        }
        return color;
    }

    function assignment(config, column) {
        if (!config) return {text: '—', off: true};
        if (config.source === 'rgb') return {text: 'RGB automatic', off: false};
        if (config.source === 'wheel') {
            const value = config.wheelValues[column];
            return value >= 0 ? {text: `${value}%`, off: false} : {text: 'Off', off: true};
        }
        const id = config.presets[column];
        if (!id) return {text: 'Off', off: true};
        const preset = session.presets.find(item => item.id === id);
        return {text: preset ? `4.${id} \xb7 ${preset.name}` : `Missing \xb7 4.${id}`, off: false};
    }

    function reorder(from, to) {
        if (state.mode === 'repair' || from === to || to < 0 || to >= state.colors.length) return;
        state.colors.splice(to, 0, state.colors.splice(from, 1)[0]);
        for (const row of state.rows.values()) {
            row.presets.splice(to, 0, row.presets.splice(from, 1)[0]);
            if (row.wheelValues) row.wheelValues.splice(to, 0, row.wheelValues.splice(from, 1)[0]);
        }
        changed({structure: true});
    }

    function remove(index) {
        if (state.mode === 'repair') return;
        if (state.colors.length === 1) { status('Keep at least one color.', true); return; }
        pendingRemovalKey = state.colors[index].key;
        $('#delete-color-message').textContent = `Delete "${state.colors[index].name}" from every group? This removes its picker buttons and row assignments.`;
        $('#delete-color-dialog').showModal();
    }

    function deleteColor(index) {
        state.colors.splice(index, 1);
        for (const row of state.rows.values()) { row.presets.splice(index, 1); row.wheelValues?.splice(index, 1); }
        changed({structure: true});
    }

    // The color editor is a dialog; picker.js drives the plane, hue slider and fields inside it.
    function edit(color) {
        if (state.mode === 'repair') return;
        const dialog = $('#color-dialog');
        state.editingColorKey = color?.key || null;
        $('#color-dialog-title').textContent = color ? `Edit ${color.name}` : 'Add color';
        $('#confirm-color').textContent = color ? 'Save color' : 'Add column';
        $('#new-color-name').value = color?.name || '';
        $('#color-dialog-error').textContent = '';
        if (!dialog.open) dialog.showModal();
        const rgb = color?.rgb || [100, 60, 0];
        picker.open('#' + rgb.map(value => Math.round(value * 2.55).toString(16).padStart(2, '0')).join(''));
        $('#new-color-name').focus();
    }

    function confirmEdit() {
        const fail = message => { $('#color-dialog-error').textContent = message; };
        if (state.mode === 'repair') return;
        if (!state.editingColorKey && state.colors.length >= 24) { fail('Use at most 24 colors.'); return; }
        const name = $('#new-color-name').value.trim();
        if (!name || new TextEncoder().encode(name).length > 32 || /[\x00-\x1f";{}\[\]]/.test(name)
            || state.colors.some(color => color.key !== state.editingColorKey && color.name.toLowerCase() === name.toLowerCase())) {
            fail('Choose a short, unique color name.'); return;
        }
        const hex = $('#new-color-rgb').value;
        if (!/^#[0-9a-f]{6}$/i.test(hex)) { fail('Enter a six-digit HEX color, for example #ff9900.'); return; }
        const rgb = [1, 3, 5].map(index => Math.round(parseInt(hex.slice(index, index + 2), 16) / 255 * 10000) / 100);
        if (state.editingColorKey) {
            const color = state.colors.find(color => color.key === state.editingColorKey);
            if (!color) { fail('This color was removed. Add it again.'); return; }
            color.name = name;
            color.rgb = rgb;
        } else {
            const key = 'custom-' + Date.now().toString(36) + '-' + state.colors.length;
            state.colors.push({key, name, rgb});
            state.selectedColor = key;
            for (const row of state.rows.values()) { row.presets.push(0); row.wheelValues?.push(-1); }
        }
        $('#color-dialog').close();
        changed({structure: true});
    }

    // Wired once: all three dialogs are part of the static shell.
    function initialize() {
        const removal = $('#delete-color-dialog');
        $('#cancel-delete-color').onclick = () => removal.close();
        removal.onclose = () => { pendingRemovalKey = null; };
        removal.oncancel = () => { pendingRemovalKey = null; };
        $('#confirm-delete-color').onclick = () => {
            const key = pendingRemovalKey;
            pendingRemovalKey = null;
            removal.close();
            const index = state.colors.findIndex(color => color.key === key);
            if (index < 0 || state.mode === 'repair' || state.colors.length === 1) return;
            deleteColor(index);
            $('#colors .color-card-main')?.focus();
        };
        const editor = $('#color-dialog');
        $('#cancel-color').onclick = () => editor.close();
        $('#confirm-color').onclick = confirmEdit;
        editor.onclose = () => { state.editingColorKey = null; };
        $('#new-color-name').oninput = () => draft.schedule();
    }

    function card(color, index, config, current) {
        const locked = state.mode === 'repair';
        const label = assignment(config, index);
        return h('article', {
            class: 'color-card' + (color === current ? ' selected' : '') + (label.off ? ' off' : ''),
            draggable: !locked,
            ondragstart: event => {
                draggingKey = color.key;
                event.dataTransfer.effectAllowed = 'move';
                event.dataTransfer.setData('text/plain', color.key);
                event.currentTarget.classList.add('dragging');
            },
            ondragend: () => {
                draggingKey = null;
                document.querySelectorAll('.color-card').forEach(node => node.classList.remove('dragging', 'drop-target'));
            },
            ondragover: event => {
                if (!draggingKey || locked) return;
                event.preventDefault();
                event.dataTransfer.dropEffect = 'move';
                event.currentTarget.classList.add('drop-target');
            },
            ondragleave: event => {
                if (!event.currentTarget.contains(event.relatedTarget)) event.currentTarget.classList.remove('drop-target');
            },
            ondrop: event => {
                event.preventDefault();
                const from = state.colors.findIndex(item => item.key === draggingKey);
                draggingKey = null;
                if (from >= 0) reorder(from, index);
            },
        },
        h('button', {type: 'button', class: 'color-card-main', 'aria-pressed': String(color === current),
            onclick: () => { state.selectedColor = color.key; changed({structure: true}); }},
        h('span', {class: 'swatch', style: {background: css(color)}}),
        h('span', {class: 'color-card-text'},
            h('span', {class: 'color-card-title'}, color.name),
            h('span', {class: 'color-card-assigned'}, label.text))),
        h('button', {type: 'button', class: 'remove-color', 'aria-label': `Delete color: ${color.name}`,
            disabled: locked || state.colors.length === 1, onclick: () => remove(index)}, '\xd7'));
    }

    function render(config) {
        const current = selected();
        $('#colors').replaceChildren(...state.colors.map((color, index) => card(color, index, config, current)));
    }

    return {initialize, render, edit, selected, css};
})();
