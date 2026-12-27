// order: 1
const executorMessage = 'Use fader executors 1-90 or buttons 101-190 on one page without crossing ranges, for example 100.1 or 100.101.';

// Shared with the Groups step: the executor range depends on how many groups are selected.
function executorError() {
    const match = /^(\d+)\.(\d+)$/.exec(state.executor.trim());
    const count = state.groups.length;
    const first = match && Number(match[2]);
    const fits = match && Number(match[1]) >= 1 && Number(match[1]) <= 9999
        && (first >= 1 && first + count - 1 <= 90 || first >= 101 && first + count - 1 <= 190);
    return fits ? null : executorMessage;
}

function hasDefinition(id) {
    return (session.definitions || []).some(definition => definition.id === id);
}

// What deleting the selected picker removes; shown on Destination and again on Review.
function deletionSummary() {
    const layout = session.layouts.find(item => item.id === state.deleteId);
    const definition = (session.definitions || []).find(item => item.id === state.deleteId);
    const heading = h('h3', null, 'This will be deleted');
    if (!definition) {
        return h('div', {class: 'panel delete-summary'}, heading,
            h('p', null, `Layout ${state.deleteId}${layout ? ` \xb7 ${layout.name}` : ''} and its registered plugin objects. No detailed list is available for it.`),
            h('p', null, 'Groups, fixtures, presets and pages are kept.'));
    }
    const [page, first] = definition.executor.split('.').map(Number);
    const last = first + definition.rows.length - 1;
    return h('div', {class: 'panel delete-summary'}, heading,
        h('dl', null,
            h('dt', null, 'Layout'), h('dd', null, `Layout ${definition.id}${layout ? ` \xb7 ${layout.name}` : ''}`),
            h('dt', null, 'Rows'), h('dd', null, `${definition.rows.length} group${definition.rows.length === 1 ? '' : 's'}: ${definition.rows.map(row => row.name).join(', ')}`),
            h('dt', null, 'Executors'), h('dd', null, definition.rows.length > 1 ? `${page}.${first} – ${page}.${last}` : `${page}.${first}`),
            h('dt', null, 'Columns'), h('dd', null, `${definition.colors.length} color column${definition.colors.length === 1 ? '' : 's'}`)),
        h('p', null, 'Groups, fixtures, presets and pages are kept.'));
}

(() => {
    const icon = path => h('svg', {viewBox: '0 0 24 24', width: 22, height: 22, fill: 'none', stroke: 'currentColor',
        'stroke-width': 1.8, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true'},
    h('path', {d: path}));

    const modes = [
        {id: 'create', title: 'Create new', subtitle: 'Build a separate picker', icon: 'M12 5v14M5 12h14'},
        {id: 'edit', title: 'Edit existing', subtitle: 'Change a saved picker', icon: 'M4 20h4L19 9l-4-4L4 16v4zM13.5 6.5l4 4'},
        {id: 'repair', title: 'Repair existing', subtitle: 'Rebuild links, keep cues',
            icon: 'M14.7 6.3a4 4 0 0 0-5.4 5.4L4 17v3h3l5.3-5.3a4 4 0 0 0 5.4-5.4l-2.4 2.4-2.1-.6-.6-2.1z'},
        {id: 'check', title: 'Check & fix', subtitle: 'Review objects changed by hand',
            icon: 'M9 11l3 3 8-8M20 12v7a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1h10'},
        {id: 'delete', title: 'Delete existing', subtitle: 'Remove a picker and its objects', destructive: true,
            icon: 'M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3'},
    ];

    // Why a mode cannot be chosen in this show, or null when it can.
    function unavailable(mode) {
        if (mode === 'edit' && !session.layouts.some(layout => hasDefinition(layout.id))) return 'No picker with a saved definition.';
        if (mode === 'repair' && !session.layouts.length) return 'No existing picker found.';
        if (mode === 'delete' && !session.layouts.some(layout => deletion.canDelete(layout.id))) return 'No picker has a creation record to delete.';
        if (mode === 'check' && !session.layouts.some(layout => deletion.canDelete(layout.id))) return 'No picker has a creation record to check.';
        return null;
    }

    function selectMode(mode) {
        if (state.mode === mode || unavailable(mode)) return;
        const previous = state.mode;
        state.mode = mode;
        // Leaving a loaded picker for Create must not carry its saved fade into the new one.
        if (mode === 'create' && (previous === 'edit' || previous === 'repair')) layoutSettings.load({fade: 0, fadeTimes: state.fadeTimes, spacing: state.spacing, fadeScope: state.fadeScope});
        if (mode === 'edit' && !hasDefinition(state.layoutId)) state.layoutId = session.layouts.find(layout => hasDefinition(layout.id)).id;
        if (mode === 'create') changed({structure: true});
        else if (deletion.active()) {
            if (!deletion.canDelete(state.deleteId)) state.deleteId = initialDeleteId();
            changed({structure: true});
        } else loadExisting();
    }

    const plainLabel = layout => `Layout ${layout.id} \xb7 ${layout.name}`;
    const statusLabel = layout => `${plainLabel(layout)} \xb7 ${hasDefinition(layout.id) ? 'Editable' : 'Repair only'}`;

    function layoutSelect(layouts, selected, onchange, label) {
        return h('select', {id: 'layout', value: String(selected), onchange: event => onchange(Number(event.target.value))},
            layouts.map(layout => h('option', {value: String(layout.id)}, label(layout))));
    }

    const labelRow = (target, text, tip) => h('div', {class: 'label-row'}, h('label', {for: target}, text), info(tip));

    function executorField(tip) {
        return h('div', {class: 'field'},
            labelRow('executor', 'First executor', tip),
            h('input', {id: 'executor', value: state.executor, inputMode: 'decimal', autocomplete: 'off',
                oninput: event => { state.executor = event.target.value; changed(); }}));
    }

    // Repair of a picker with a saved definition takes every value from it, so the executor is only shown.
    function fixedExecutor() {
        return h('div', {class: 'field'},
            h('div', {class: 'label-row'}, h('span', null, 'First executor'), info("Repair keeps the picker's original executors, so this cannot be changed.")),
            h('p', {class: 'readonly-value'}, state.executor));
    }

    function existingFields() {
        const repair = state.mode === 'repair';
        const legacy = repair && !hasDefinition(state.layoutId);
        const picker = session.layouts.length
            ? h('div', {class: 'field'}, labelRow('layout', 'Existing picker', repair
                ? 'Repair rebuilds the layout, macros, images and links and keeps the existing color cues, enabled colors and fade times.'
                : 'Loaded from the saved definition. Only changed assignments are recorded; "Refresh" reloads presets whose contents changed.'),
            layoutSelect(session.layouts, state.layoutId, id => { state.layoutId = id; loadExisting(); }, statusLabel))
            : h('p', {class: 'note'}, 'No Color Picker layouts were found in this show.');
        if (repair && !legacy) return h('div', {class: 'fields'}, picker, fixedExecutor());
        return h('div', {class: 'fields'}, picker, executorField(legacy
            ? "This picker has no saved definition: enter its original first executor, then select its original groups in their original order."
            : "Faders 1-90 or buttons 101-190, for example 100.1 or 100.101. All groups must fit in the same range. Change it to move this picker's executors."));
    }

    function checkFields() {
        const layouts = session.layouts.filter(layout => deletion.canDelete(layout.id));
        return [
            h('div', {class: 'fields'}, h('div', {class: 'field'},
                labelRow('layout', 'Picker to check', 'Compares every object with what the plugin created. If something is different, a new page lists it and you choose what to do with each one.'),
                layoutSelect(layouts, state.deleteId, id => { state.deleteId = id; changed({structure: true}); }, plainLabel))),
            h('p', {class: 'note'}, 'Checking changes nothing. If objects differ, you decide what happens to each one before anything is applied.'),
        ];
    }

    function deleteFields() {
        const layouts = session.layouts.filter(layout => deletion.canDelete(layout.id));
        if (!layouts.length) return h('p', {class: 'note'}, 'No picker in this show has a complete creation record, so none can be deleted.');
        return [
            h('div', {class: 'fields'}, h('div', {class: 'field'},
                labelRow('layout', 'Picker to delete', 'Only pickers with a complete creation ownership record can be deleted. MA2 verifies every object, lets you review the ones that changed and asks for confirmation.'),
                layoutSelect(layouts, state.deleteId, id => { state.deleteId = id; changed({structure: true}); }, plainLabel))),
            deletionSummary(),
            h('p', {class: 'note danger-text'}, "Can't be undone. Save your show first."),
        ];
    }

    // Pickers that a newer plugin made are left out of every list, so say why they are missing.
    function newerPickersNote() {
        const pickers = session.newerPickers || [];
        if (!pickers.length) return null;
        return h('p', {class: 'note', role: 'status'},
            pickers.map(picker => `Layout ${picker.id} needs The Picker Plugin v${picker.version} or newer.`).join(' ')
            + ' Update the plugin to edit, repair, check or delete it here.');
    }

    function render(container) {
        if (unavailable(state.mode)) state.mode = 'create';
        container.append(
            h('div', {class: 'step-heading'}, h('h2', null, 'Destination')),
            h('div', {class: 'mode-cards', role: 'radiogroup', 'aria-label': 'Picker operation'}, modes.map(mode => h('button', {
                type: 'button',
                role: 'radio',
                class: 'mode-card' + (mode.destructive ? ' destructive' : ''),
                'aria-checked': String(state.mode === mode.id),
                disabled: Boolean(unavailable(mode.id)),
                onclick: () => selectMode(mode.id),
            }, h('span', {class: 'mode-icon'}, icon(mode.icon)),
            h('span', {class: 'mode-text'}, h('span', {class: 'mode-title'}, mode.title),
                h('span', {class: 'mode-subtitle'}, unavailable(mode.id) || mode.subtitle)),
            h('span', {class: 'radio-dot'})))),
            newerPickersNote() || '',
            h('div', {class: 'panel'}, state.mode === 'create'
                ? h('div', {class: 'fields'}, executorField('One executor per group: faders 1-90 or buttons 101-190, for example 100.1 or 100.101. All groups must fit in the same range. Missing pages are created; existing pages are kept.'))
                : state.mode === 'delete' ? deleteFields() : state.mode === 'check' ? checkFields() : existingFields()));
    }

    function errors() {
        if (deletion.active()) {
            return deletion.canDelete(state.deleteId) ? [] : ['Choose a picker with a verified creation ownership record, or switch to another destination.'];
        }
        const messages = [executorError()].filter(Boolean);
        if (state.mode !== 'create') {
            if (!session.layouts.some(layout => layout.id === state.layoutId)) messages.push('Choose an existing Color Picker layout, or switch to Create new.');
            else if (state.mode === 'edit' && !hasDefinition(state.layoutId)) messages.push('This older picker has no editable definition. Use Repair to keep its cues, or Create new.');
        }
        return messages;
    }

    registerStep({
        name: 'destination',
        order: 1,
        title: 'Destination',
        available: () => true,
        render,
        errors,
        summary: () => {
            if (deletion.active()) {
                const layout = session.layouts.find(item => item.id === state.deleteId);
                return `${state.mode === 'delete' ? 'Delete' : 'Check'} ${layout ? plainLabel(layout) : `Layout ${state.deleteId}`}`;
            }
            const executor = `Executor ${state.executor.trim()}`;
            if (state.mode === 'create') return `Create new · ${executor}`;
            const layout = session.layouts.find(item => item.id === state.layoutId);
            return `${state.mode === 'edit' ? 'Edit' : 'Repair'} ${layout ? plainLabel(layout) : `Layout ${state.layoutId}`} · ${executor}`;
        },
    });
})();
