const layoutSettings = (() => {
    const defaults = {columnGap: 0.15, rowGap: 0.45, allGap: 1.35};
    const defaultTimes = [0, 0.25, 0.5, 1, 5, 10];
    // colors: the buttons time only the picker's own Gotos. show: they drive the Exec Time master (SpecialMaster 2.3).
    const fadeScopes = ['colors', 'show'];

    // state.fade and state.spacing keep the typed text so drafts restore exactly what was entered.
    function load(options) {
        const times = [...(options.fadeTimes || defaultTimes)];
        const selected = Number(options.fade || 0);
        if (!times.includes(selected)) times.push(selected);
        state.fadeTimes = times.sort((a, b) => a - b);
        state.fade = String(selected);
        state.fadeScope = fadeScopes.includes(options.fadeScope) ? options.fadeScope : 'colors';
        state.spacing = Object.fromEntries(Object.keys(defaults).map(key => [key, String(options.spacing?.[key] ?? defaults[key])]));
    }

    function check() {
        const selected = Number(state.fade);
        if (!state.fade.trim() || !Number.isFinite(selected) || selected < 0 || selected > 60) return 'Fade must be between 0 and 60 seconds.';
        const times = state.fadeTimes.includes(selected) ? state.fadeTimes : [...state.fadeTimes, selected];
        if (times.length < 1 || times.length > 12 || new Set(times).size !== times.length
            || times.some(value => !Number.isFinite(value) || value < 0 || value > 60)) return 'Choose 1-12 unique fade times from 0 to 60 seconds.';
        for (const key of Object.keys(defaults)) {
            const text = state.spacing[key].trim(), value = Number(text);
            if (!text || !Number.isFinite(value) || value < 0 || value > 10) return 'Layout gaps must be between 0 and 10.';
        }
        return null;
    }

    function packet() {
        const message = check();
        if (message) throw Error(message);
        const selected = Number(state.fade);
        const times = state.fadeTimes.includes(selected) ? [...state.fadeTimes] : [...state.fadeTimes, selected];
        const spacing = {};
        for (const key of Object.keys(defaults)) spacing[key] = Number(state.spacing[key].trim());
        return {fadeTimes: times.sort((a, b) => a - b), spacing, fadeScope: state.fadeScope};
    }

    function gaps() {
        const result = {};
        for (const key of Object.keys(defaults)) {
            const value = Number(state.spacing[key]);
            result[key] = state.spacing[key].trim() !== '' && Number.isFinite(value) && value >= 0 && value <= 10 ? value : defaults[key];
        }
        return result;
    }

    function fitPreview() {
        const preview = $('#preview'), canvas = $('.preview-canvas');
        const style = getComputedStyle(preview);
        const available = preview.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
        canvas.style.zoom = '1';
        if (available > 0 && canvas.scrollWidth > 0) canvas.style.zoom = String(Math.min(1, available / canvas.scrollWidth));
    }

    // The fade chips shown next to the color rows in the preview column.
    function renderPreview() {
        // In show mode MA2 starts with no time button lit, because building never touches Exec Time.
        $('#time-preview').replaceChildren(...state.fadeTimes.map(time => h('span',
            {'aria-label': `Fade ${time} seconds`, 'aria-current': String(state.fadeScope === 'colors' && time === Number(state.fade))},
            h('small', {class: 'time-label'}, `${time} s`))));
        const spacing = gaps();
        $('#time-preview').style.marginLeft = `${(0.75 + spacing.columnGap) * 24}px`;
        $('#time-preview').style.columnGap = `${spacing.columnGap * 24}px`;
        $('#time-preview').style.rowGap = `${(Math.max(1 + spacing.rowGap, 1.6) - 1) * 24}px`;
        fitPreview();
    }

    // Actions used by the Layout step. addTime returns an error message or null.
    function addTime(text) {
        const value = Number(text.trim());
        if (state.mode === 'repair') return null;
        if (!text.trim() || !Number.isFinite(value) || value < 0 || value > 60 || state.fadeTimes.includes(value) || state.fadeTimes.length >= 12) {
            return 'Add a unique time from 0 to 60 seconds; at most 12 times.';
        }
        state.fadeTimes = [...state.fadeTimes, value].sort((a, b) => a - b);
        state.pendingFade = '';
        return null;
    }

    function removeTime(time) {
        if (state.mode === 'repair' || state.fadeTimes.length === 1) return;
        state.fadeTimes = state.fadeTimes.filter(value => value !== time);
        if (Number(state.fade) === time) state.fade = String(state.fadeTimes[0]);
    }

    function reset() {
        if (state.mode === 'repair') return;
        load({fade: 0});
        state.pendingFade = '';
    }

    function snapshot() {
        return {fadeTimes: [...state.fadeTimes], spacing: {...state.spacing}, pendingTime: state.pendingFade, fadeScope: state.fadeScope};
    }

    function setScope(scope) {
        if (state.mode === 'repair' || !fadeScopes.includes(scope)) return;
        state.fadeScope = scope;
    }

    function validateSnapshot(data) {
        if (!data) return;
        if (!Array.isArray(data.fadeTimes) || data.fadeTimes.length < 1 || data.fadeTimes.length > 12
            || new Set(data.fadeTimes).size !== data.fadeTimes.length
            || data.fadeTimes.some(value => !Number.isFinite(value) || value < 0 || value > 60)
            || !data.spacing || Object.keys(defaults).some(key => typeof data.spacing[key] !== 'string' || data.spacing[key].length > 100)
            || typeof data.pendingTime !== 'string' || data.pendingTime.length > 100
            || data.fadeScope !== undefined && !fadeScopes.includes(data.fadeScope)) throw Error('Invalid draft layout settings.');
    }

    function restore(data, fade) {
        validateSnapshot(data);
        load({fade: Number(fade), fadeTimes: data?.fadeTimes, fadeScope: data?.fadeScope});
        state.fade = fade;
        if (data) {
            state.spacing = {...data.spacing};
            state.pendingFade = data.pendingTime;
        }
    }

    // Once per page: refit the preview whenever its column changes size.
    function initialize() {
        if (typeof ResizeObserver !== 'undefined') new ResizeObserver(fitPreview).observe($('#preview'));
    }

    return {initialize, load, addTime, removeTime, reset, setScope, renderPreview, check, packet, gaps, snapshot, validateSnapshot, restore};
})();
