const session = JSON.parse($('#session').textContent);
@build:images

// The layout the packet's repairId names by default: the requested target, else the first layout.
function initialLayoutId() {
    if (session.repairId) return session.layouts.some(layout => layout.id === session.repairId) ? session.repairId : 0;
    return session.layouts[0]?.id ?? 0;
}

function initialDeleteId() {
    const deletable = session.layouts.filter(layout => (session.deletableLayouts || []).includes(layout.id));
    return deletable.find(layout => layout.id === session.repairId)?.id ?? deletable[0]?.id ?? 0;
}

// Every value the user can change lives here; the DOM only displays it.
const state = {
    mode: 'create', // create | edit | repair | check | delete
    step: 'destination',
    visited: new Set(['destination']),
    groups: session.selected.filter(id => session.groups.some(group => group.id === id)),
    rows: new Map((session.rows || []).map(row => [row.group, row])),
    editGroup: null,
    selectedColor: null,
    colors: session.colors.map(color => ({...color, key: color.key || color.name.toLowerCase().replaceAll(' ', '-')})),
    executor: session.executor,
    layoutId: initialLayoutId(),
    deleteId: initialDeleteId(),
    fade: '0',
    fadeTimes: [],
    fadeScope: 'colors',
    spacing: {},
    pendingFade: '',
    busy: false,
    ended: false,
    revision: 0,
    editingColorKey: null,
};
// A new picker starts at 0 s; the fade Lua remembers from the last run is ignored (Edit/Repair load the picker's own).
layoutSettings.load({...session, fade: 0});
try { state.revision = Number(sessionStorage.getItem('tppw-revision-' + session.session) || 0); } catch {}
const originalColors = new Map(state.colors.map(color => [color.key, {...color, rgb: [...color.rgb]}]));
const originalImages = new Map(state.colors.map((color, index) => [color.key, images[index]]));
const imageCache = new Map();

function usesOriginalImage(color) {
    const original = originalColors.get(color.key);
    return original && original.rgb.every((value, index) => value === color.rgb[index]);
}

function colorImages(color) {
    if (usesOriginalImage(color)) return [originalImages.get(color.key), null];
    const key = color.key + ':' + color.rgb.join(',');
    if (!imageCache.has(key)) {
        const canvas = document.createElement('canvas');
        canvas.width = canvas.height = 29;
        const context = canvas.getContext('2d');
        const rgb = `rgb(${color.rgb.map(value => Math.round(value * 2.55)).join(',')})`;
        context.fillStyle = '#000'; context.fillRect(0, 0, 29, 29);
        context.fillStyle = rgb; context.fillRect(0, 0, 29, 29);
        context.fillStyle = '#000'; context.fillRect(3, 3, 23, 23);
        const empty = canvas.toDataURL('image/png').split(',')[1];
        context.fillStyle = rgb; context.fillRect(0, 0, 29, 29);
        imageCache.set(key, [empty, canvas.toDataURL('image/png').split(',')[1]]);
    }
    return imageCache.get(key);
}

function loadExisting() {
    state.editingColorKey = null;
    const definition = (session.definitions || []).find(item => item.id === state.layoutId);
    if (definition) {
        state.colors = definition.colors.map(color => ({...color}));
        state.groups = definition.rows.map(row => row.group);
        state.rows = new Map(definition.rows.map(row => [row.group, {...row, presets: [...row.presets], wheelValues: row.wheelValues ? [...row.wheelValues] : undefined, refresh: 0}]));
        state.editGroup = state.groups[0];
        state.executor = definition.executor;
        layoutSettings.load(definition);
    }
    changed({structure: true});
}

// Groups the picker being edited already has, from its saved definition; empty outside Edit.
function originalGroups() {
    if (state.mode !== 'edit') return [];
    return (session.definitions || []).find(item => item.id === state.layoutId)?.rows.map(row => row.group) ?? [];
}

// Actions that destroy objects get a banner on Review and a confirmation before the download:
// Delete, and Edit when groups are added or removed. Returns null for everything else.
function riskSummary() {
    if (state.mode === 'delete') {
        return {kind: 'delete', title: 'Delete picker?', action: 'Delete', lines: [
            `This permanently deletes Layout ${state.deleteId} and the picker's executors, sequences, macros and images. It can't be undone. Save your show first.`]};
    }
    if (state.mode !== 'edit') return null;
    const original = originalGroups();
    const added = state.groups.filter(id => !original.includes(id)).map(id => settings(id).name);
    const removed = original.filter(id => !state.groups.includes(id)).map(groupName);
    if (!added.length && !removed.length) return null;
    return {kind: 'edit', title: 'Change picker groups?', action: 'Apply changes', lines: [
        added.length && `Adding: ${added.join(', ')}`,
        removed.length && `Removing: ${removed.join(', ')} \u2014 its executor and sequence will be deleted.`,
        `Executors will be re-packed from ${state.executor.trim()}. Old macro and image ranges are replaced. Save your show first.`].filter(Boolean)};
}

function confirmRisk(risk) {
    return new Promise(resolve => {
        const dialog = $('#confirm-dialog');
        const accept = $('#accept-confirm');
        $('#confirm-title').textContent = risk.title;
        $('#confirm-message').replaceChildren(...risk.lines.map(line => h('p', null, line)));
        accept.textContent = risk.action;
        accept.className = risk.kind === 'delete' ? 'danger' : 'primary';
        const finish = result => { dialog.close(); resolve(result); };
        accept.onclick = () => finish(true);
        $('#cancel-confirm').onclick = () => finish(false);
        dialog.oncancel = () => resolve(false);
        dialog.showModal();
    });
}

function groupName(id) {
    return session.groups.find(group => group.id === id)?.name || `Group ${id}`;
}

function settings(id) {
    if (!state.rows.has(id)) {
        state.rows.set(id, {group: id, name: groupName(id), source: 'rgb', refresh: 0,
            presets: state.colors.map(() => 0)});
        wheelMatch.applyDefault(state.rows.get(id));
    }
    const row = state.rows.get(id);
    row.wheelAttribute ||= 'Color1';
    row.wheelValues ||= state.colors.map(() => -1);
    row.timing ||= defaultTiming(row.source);
    return row;
}

// A color wheel that fades slowly crosses every color in between, so wheel rows start as instant.
function defaultTiming(source) {
    return source === 'wheel' ? 'instant' : 'buttons';
}

// Only switching to or from the wheel resets the timing; other source changes keep the user's choice.
function setSource(row, source) {
    if ((row.source === 'wheel') !== (source === 'wheel')) row.timing = defaultTiming(source);
    row.source = source;
}

function enabled(id, column) {
    const row = settings(id);
    return row.source === 'rgb' || (row.source === 'wheel' ? row.wheelValues[column] >= 0 : row.presets[column] > 0);
}

// Every (group, color) pair that will have no button; Review turns these into warnings.
function disabledAssignments() {
    return state.groups.flatMap(id => {
        const row = settings(id);
        if (row.source === 'rgb') return [];
        return state.colors.filter((color, column) => !enabled(id, column)).map(color => ({group: row.name, color: color.name}));
    });
}

function status(message, error = false) {
    $('#status').textContent = message;
    $('#status').classList.toggle('error', error);
}

// Navigation

function stepByName(name) {
    return steps.find(step => step.name === name);
}

function availableSteps() {
    return steps.filter(step => step.available(state));
}

function stepErrors(step) {
    return step.available(state) ? step.errors(state) : [];
}

function goTo(name) {
    const target = stepByName(name);
    if (!target?.available(state)) return;
    state.step = name;
    state.visited.add(name);
    renderStep();
    refresh();
    $('#content').scrollTop = 0;
}

function goNext() {
    const list = availableSteps();
    const current = stepByName(state.step);
    if (stepErrors(current).length) { refresh(); return; }
    const target = list[list.indexOf(current) + 1];
    if (target) goTo(target.name);
}

function goBack() {
    const list = availableSteps();
    const target = list[list.indexOf(stepByName(state.step)) - 1];
    if (target) goTo(target.name);
}

// Rendering. structure=true rebuilds the current step (add/remove/reorder, source changes);
// otherwise only the preview, sidebar and footer refresh so typing keeps its focus.

function renderStep() {
    const container = $('#step');
    container.replaceChildren();
    // The side panel (Colors inspector, Review's "After saving") is filled by the step that needs it.
    $('#side-panel').hidden = true;
    $('#side-panel').replaceChildren();
    stepByName(state.step).render(container);
}

function changed({structure = false} = {}) {
    if (!stepByName(state.step).available(state)) goTo(availableSteps()[0].name);
    else {
        if (structure) renderStep();
        refresh();
    }
    draft.schedule();
}

function refresh() {
    stepByName(state.step).refresh?.();
    renderPreview();
    renderSidebar();
    renderFooter();
    renderStatus();
}

function renderSidebar() {
    $('#steps').replaceChildren(...steps.map((step, index) => {
        const available = step.available(state);
        const current = step.name === state.step;
        const visited = state.visited.has(step.name);
        const done = available && visited && !current && step.errors(state).length === 0;
        const classes = ['step-item', done && 'done', !available && 'unavailable', available && !visited && !current && 'locked'];
        return h('li', null, h('button', {
            type: 'button',
            class: classes.filter(Boolean).join(' '),
            disabled: !available || (!visited && !current),
            'aria-current': current ? 'step' : null,
            onclick: () => goTo(step.name),
        },
        h('span', {class: 'step-index'}, done ? '✓' : String(index + 1)),
        h('span', {class: 'step-title'}, step.title)));
    }));
}

function renderFooter() {
    const list = availableSteps();
    const current = stepByName(state.step);
    const next = list[list.indexOf(current) + 1];
    const deleting = state.mode === 'delete';
    $('#back').disabled = state.busy || state.ended || list.indexOf(current) <= 0;
    $('#step-count').textContent = `Step ${steps.indexOf(current) + 1} of ${steps.length}`;
    $('#next').textContent = next ? `Next: ${next.title} →` : deleting ? 'Prepare deletion' : state.mode === 'check' ? 'Check picker' : state.mode === 'repair' ? 'Repair picker' : 'Generate Color Picker';
    $('#next').classList.toggle('primary', !(deleting && !next));
    $('#next').classList.toggle('danger', deleting && !next);
    $('#next').disabled = state.busy || state.ended || stepErrors(current).length > 0;
}

function renderStatus() {
    const errors = stepErrors(stepByName(state.step));
    status(errors.join(' '), errors.length > 0);
}

function renderPreview() {
    const empty = deletion.active();
    $('#preview-title').textContent = state.step === 'review' && !empty ? 'Final layout' : 'Layout preview';
    $('#preview').hidden = empty;
    $('#preview-empty').hidden = !empty;
    if (empty) return;
    const spacing = layoutSettings.gaps();
    const rows = state.groups.length ? state.groups : [null];
    $('#color-preview').replaceChildren(...[...rows, 'ALL'].map(id => h('div', {
        class: 'preview-row' + (id === 'ALL' ? ' all' : ''),
        style: {
            gridTemplateColumns: `62px repeat(${state.colors.length}, 24px)`,
            columnGap: `${spacing.columnGap * 24}px`,
            marginBottom: `${spacing.rowGap * 24}px`,
            marginTop: id === 'ALL' ? `${spacing.allGap * 24}px` : '',
        },
    },
    h('span', {class: 'preview-name'}, id === 'ALL' ? 'ALL' : id === null ? 'Group' : settings(id).name),
    state.colors.map((color, column) => {
        const active = id === null || (id === 'ALL' ? state.groups.some(group => enabled(group, column)) : enabled(id, column));
        return active
            ? h('img', {src: 'data:image/png;base64,' + colorImages(color)[0], alt: color.name})
            : h('span', {class: 'missing-swatch', title: `${color.name} unavailable`}, '·');
    }))));
    layoutSettings.renderPreview();
}

// Saving. Each step validates its own part; packet() stops at the first message.

function packet() {
    for (const step of steps) {
        const [message] = stepErrors(step);
        if (message) throw Error(message);
    }
    const rows = state.groups.map(id => {
        const row = settings(id);
        const result = {group: id, name: row.name.trim(), source: row.source, refresh: row.refresh || 0, presets: [...row.presets], timing: row.timing};
        if (row.source === 'wheel') {
            result.wheelAttribute = row.wheelAttribute;
            result.wheelValues = [...row.wheelValues];
        }
        return result;
    });
    const colors = state.colors.map(color => {
        const value = {key: color.key, name: color.name, rgb: [...color.rgb]};
        if (!usesOriginalImage(color)) [value.empty, value.full] = colorImages(color);
        return value;
    });
    return {version: 3, session: session.session, mode: state.mode, groups: [...state.groups], rows, colors, executor: state.executor.trim(), fade: Number(state.fade), repairId: state.layoutId, ...layoutSettings.packet()};
}

// What the page tells the user after downloading each kind of request.
const savedMessages = {
    delete: ['Deletion request saved', 'Deletion request downloaded. Return to MA2 and press OK to verify objects and review the final confirmation.'],
    check: ['Check request saved', 'Check request downloaded. Return to MA2 and press OK to compare the objects.'],
    fix: ['Choices saved', 'Choices downloaded. Return to MA2 and press OK to apply them.'],
    default: ['Configuration saved', 'Download requested. Return to MA2 and press OK. Standard Downloads is checked automatically.'],
};

// createRequest builds and validates the packet; it throws the message to show.
async function saveConfiguration(createRequest) {
    if (state.busy || state.ended) return;
    state.busy = true;
    if (!session.review) renderFooter();
    try {
        draft.assertCurrent();
        const request = createRequest();
        if (state.revision >= 20) throw Error('This session has 20 downloads. Start a new plugin session to continue.');
        request.revision = ++state.revision;
        try { sessionStorage.setItem('tppw-revision-' + session.session, String(state.revision)); } catch {}
        const text = JSON.stringify(request, null, 2) + '\n';
        const url = URL.createObjectURL(new Blob([text], {type: 'application/json'}));
        const link = h('a', {href: url, download: session.filename.replace(/\.json$/, `-r${state.revision}.json`)});
        document.body.append(link);
        link.click();
        link.remove();
        draft.clear();
        setTimeout(() => URL.revokeObjectURL(url), 1000);
        const [title, message] = savedMessages[request.mode] || savedMessages.default;
        status(message);
        $('#saved-title').textContent = title;
        $('#saved-dialog').showModal();
        return true;
    } catch (error) {
        status(error.name === 'AbortError' ? 'Save cancelled. Your settings are still here.' : error.message || 'Save failed.', error.name !== 'AbortError');
    } finally {
        state.busy = false;
        if (session.review) objectReview.refresh();
        else renderFooter();
    }
}

$('#close-saved').onclick = () => $('#saved-dialog').close();
$('#back').onclick = goBack;
$('#next').onclick = () => {
    if (availableSteps().at(-1) !== stepByName(state.step)) goNext();
    else if (!stepErrors(stepByName(state.step)).length) {
        const risk = riskSummary();
        const save = () => saveConfiguration(deletion.active() ? deletion.packet : packet);
        if (risk) confirmRisk(risk).then(confirmed => { if (confirmed) save(); });
        else save();
    }
};
if (session.review) objectReview.initialize();
else {
    layoutSettings.initialize();
    columns.initialize();
    picker.initialize();
    renderStep();
    refresh();
    draft.initialize();
    // A draft belongs to this show, so it is offered first.
    if (!draft.isPending()) carriedSettings.ask();
}
sessionWatch.initialize();
