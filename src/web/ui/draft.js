const draft = (() => {
    const storageKey = 'tppw-draft-v1';
    const activeKey = 'tppw-active-session';
    let storage = null, timer = 0, dirty = false, ready = false, pending = null;

    function message(text) { $('#draft-status').textContent = text; }

    function assertCurrent() {
        if (storage && storage.getItem(activeKey) !== session.session) {
            throw Error('A newer configuration is open. Continue in the newest plugin page.');
        }
    }

    function snapshot() {
        const rows = [...state.rows.values()].map(row => ({
            group: row.group, name: row.name, source: row.source, refresh: row.refresh || 0, timing: row.timing,
            presets: [...row.presets], wheelAttribute: row.wheelAttribute || 'Color1',
            wheelValues: row.wheelValues ? [...row.wheelValues] : state.colors.map(() => -1),
        }));
        return {
            groups: [...state.groups], rows, editGroup: state.editGroup, mode: state.mode,
            colors: state.colors.map(color => ({key: color.key, name: color.name, rgb: [...color.rgb]})),
            executor: state.executor, fade: state.fade, layout: String(state.layoutId || ''), layoutSettings: layoutSettings.snapshot(),
            editor: !$('#color-dialog').open ? null : {
                key: state.editingColorKey, name: $('#new-color-name').value, hex: $('#new-color-rgb').value,
            },
        };
    }

    function flush() {
        clearTimeout(timer); timer = 0;
        // Delete and Check have no draft; keep whatever draft the other modes saved.
        if (!ready || !storage || !dirty || pending || deletion.active()) return;
        try {
            assertCurrent();
            storage.setItem(storageKey, JSON.stringify({version: 1, showId: session.showId, data: snapshot()}));
            dirty = false;
            message('Draft saved in this browser. Save downloads the configuration and clears the draft.');
        } catch (error) {
            message(error.message || 'Draft could not be saved. Keep this page open until Save.');
        }
    }

    function schedule() {
        if (!ready || !storage || pending) return;
        dirty = true;
        clearTimeout(timer);
        timer = setTimeout(flush, 200);
    }

    function clear() {
        clearTimeout(timer); timer = 0; dirty = false;
        if (!storage) return;
        assertCurrent();
        storage.removeItem(storageKey);
        message('Draft cleared. Further changes will start a new draft.');
    }

    function validate(data) {
        const text = value => typeof value === 'string' && value.length <= 200;
        if (!data || !['create', 'edit', 'repair'].includes(data.mode) || !Array.isArray(data.groups)
            || data.groups.length > 8 || new Set(data.groups).size !== data.groups.length
            || !data.groups.every(id => Number.isInteger(id) && id > 0 && id <= 9999)
            || !Array.isArray(data.colors) || data.colors.length < 1 || data.colors.length > 24
            || !Array.isArray(data.rows) || data.rows.length > session.groups.length + 100
            || !text(data.executor) || !text(data.fade) || !text(data.layout)) throw Error('Invalid draft.');
        const keys = new Set();
        for (const color of data.colors) {
            if (!color || typeof color.key !== 'string' || !/^[\w-]{1,32}$/.test(color.key) || keys.has(color.key)
                || !text(color.name) || !Array.isArray(color.rgb) || color.rgb.length !== 3
                || !color.rgb.every(value => Number.isFinite(value) && value >= 0 && value <= 100)) throw Error('Invalid draft colors.');
            keys.add(color.key);
        }
        const ids = new Set();
        for (const row of data.rows) {
            if (!row || !Number.isInteger(row.group) || ids.has(row.group) || !text(row.name)
                || !['rgb', 'preset', 'wheel'].includes(row.source) || !Array.isArray(row.presets)
                || row.presets.length !== data.colors.length
                || !row.presets.every(id => Number.isInteger(id) && id >= 0 && id <= 9999)
                || !['Color1', 'Color2', 'Color3'].includes(row.wheelAttribute)
                || row.timing !== undefined && !['buttons', 'instant'].includes(row.timing)
                || !Array.isArray(row.wheelValues) || row.wheelValues.length !== data.colors.length
                || !row.wheelValues.every(Number.isFinite)) throw Error('Invalid draft rows.');
            ids.add(row.group);
        }
        if (!data.groups.every(id => ids.has(id))) throw Error('Draft row settings are missing.');
        if (data.editor && (!text(data.editor.name) || !text(data.editor.hex)
            || data.editor.key !== null && !keys.has(data.editor.key))) throw Error('Invalid draft color editor.');
        layoutSettings.validateSnapshot(data.layoutSettings);
        return data;
    }

    function resume() {
        assertCurrent();
        const data = pending;
        const available = new Set(session.groups.map(group => group.id));
        const removedGroups = data.groups.some(id => !available.has(id));
        state.groups = data.groups.filter(id => available.has(id));
        state.rows = new Map(data.rows.filter(row => available.has(row.group)).map(row => [row.group, {
            group: row.group, name: row.name, source: row.source, refresh: row.refresh === 1 ? 1 : 0, timing: row.timing,
            presets: [...row.presets], wheelAttribute: row.wheelAttribute, wheelValues: [...row.wheelValues],
        }]));
        state.colors = data.colors.map(color => ({key: color.key, name: color.name, rgb: [...color.rgb]}));
        state.editGroup = data.editGroup;
        state.mode = data.mode;
        const missingLayout = state.mode !== 'create' && (!session.layouts.some(layout => String(layout.id) === data.layout)
            || state.mode === 'edit' && !(session.definitions || []).some(layout => String(layout.id) === data.layout));
        if (missingLayout) state.mode = 'create';
        state.executor = data.executor;
        layoutSettings.restore(data.layoutSettings, data.fade);
        state.layoutId = Number(data.layout) || 0;
        pending = null;
        $('#draft-dialog').close();
        if (data.editor && state.mode !== 'repair') goTo('colors');
        else render();
        if (data.editor && state.mode !== 'repair') {
            columns.edit(data.editor.key ? state.colors.find(color => color.key === data.editor.key) : null);
            $('#new-color-name').value = data.editor.name;
            picker.setHex(data.editor.hex);
            $('#new-color-rgb').value = data.editor.hex;
        }
        schedule(); flush();
        status(removedGroups || missingLayout
            ? 'Draft resumed. Missing groups were removed or an unavailable layout was switched to Create new. Review the settings.'
            : 'Draft resumed with the current show inventory. Review any Missing presets, then Save.');
    }

    function initialize() {
        ready = true;
        try {
            storage = window.localStorage;
            storage.setItem(activeKey, session.session);
            const raw = storage.getItem(storageKey);
            if (raw) {
                if (raw.length > 150000) throw Error('Draft is too large.');
                const saved = JSON.parse(raw);
                if (saved.showId !== session.showId) {
                    storage.removeItem(storageKey);
                    message('Previous show draft discarded.');
                } else {
                    if (saved.version !== 1) throw Error('Unsupported draft version.');
                    pending = validate(saved.data);
                    $('#draft-message').textContent = `An unfinished configuration was found for ${session.showName || 'this show'}. Resume it or start fresh?`;
                    $('#draft-dialog').showModal();
                }
            }
        } catch {
            if (storage) {
                try { storage.removeItem(storageKey); message('The saved draft could not be read. Starting fresh.'); }
                catch { storage = null; }
            }
            if (!storage) message('Draft storage is unavailable in this browser. Keep the page open until Save.');
        }
        $('#resume-draft').onclick = () => {
            try { resume(); } catch (error) { message(error.message); }
        };
        $('#discard-draft').onclick = () => {
            try { clear(); pending = null; $('#draft-dialog').close(); carriedSettings.ask(); }
            catch (error) { message(error.message); }
        };
        $('#draft-dialog').oncancel = event => event.preventDefault();
        for (const eventName of ['input', 'change', 'click']) {
            document.addEventListener(eventName, event => {
                if (event.target.closest('#step') && event.target.id !== 'search') schedule();
            });
        }
        window.addEventListener('pagehide', flush);
        window.addEventListener('beforeunload', flush);
        document.addEventListener('visibilitychange', () => { if (document.hidden) flush(); });
        window.addEventListener('storage', event => {
            if (event.key === activeKey) {
                try { assertCurrent(); } catch (error) { message(error.message); }
            }
        });
    }

    return {initialize, schedule, clear, assertCurrent, isPending: () => pending !== null};
})();
