// order: 4
(() => {
    const maxTimes = 12;
    const gapFields = [['columnGap', 'Horizontal gap'], ['rowGap', 'Vertical gap'], ['allGap', 'ALL row gap']];

    function fadeCard(locked) {
        const add = () => {
            const message = layoutSettings.addTime($('#new-fade').value);
            if (message) { status(message, true); return; }
            changed({structure: true});
            $('#new-fade').focus();
        };
        return h('section', {class: 'panel'},
            h('h3', null, 'Fade buttons ', info('The yellow chip is the starting fade. These buttons also appear in the MA2 layout and set the fade for the next color changes. Up to 12 times, 0-60 seconds.')),
            h('div', {class: 'chips', role: 'group', 'aria-label': 'Fade times'}, state.fadeTimes.map(time => h('span',
                {class: 'chip fade-chip' + (time === Number(state.fade) ? ' selected' : '')},
                h('button', {type: 'button', class: 'chip-main', disabled: locked, 'aria-pressed': String(time === Number(state.fade)),
                    onclick: () => { state.fade = String(time); changed({structure: true}); }}, `${time} s`),
                h('button', {type: 'button', class: 'chip-remove', 'aria-label': `Remove fade time ${time} seconds`,
                    disabled: locked || state.fadeTimes.length === 1,
                    onclick: () => { layoutSettings.removeTime(time); changed({structure: true}); }}, '\xd7')))),
            h('div', {class: 'fade-add'},
                h('input', {id: 'new-fade', type: 'number', min: 0, max: 60, step: '0.001', placeholder: 'Seconds', 'aria-label': 'New fade time',
                    value: state.pendingFade, disabled: locked,
                    oninput: event => { state.pendingFade = event.target.value; },
                    onkeydown: event => { if (event.key === 'Enter') add(); }}),
                h('button', {type: 'button', disabled: locked || state.fadeTimes.length >= maxTimes, onclick: add}, '+ Add time'),
                h('span', {class: 'caption'}, `${state.fadeTimes.length} / ${maxTimes}`)));
    }

    // Slider and number box edit the same state value; each updates the other in place so typing keeps focus.
    function gapRow([key, label], locked) {
        const typed = Number(state.spacing[key]);
        const range = h('input', {type: 'range', min: 0, max: 10, step: '0.05', disabled: locked, 'aria-label': `${label} slider`,
            value: String(Number.isFinite(typed) ? Math.min(10, Math.max(0, typed)) : 0)});
        const number = h('input', {type: 'number', min: 0, max: 10, step: '0.05', disabled: locked, 'aria-label': label, value: state.spacing[key]});
        range.oninput = () => { number.value = range.value; state.spacing[key] = range.value; changed(); };
        number.oninput = () => {
            state.spacing[key] = number.value;
            if (Number.isFinite(Number(number.value)) && number.value.trim() !== '') range.value = number.value;
            changed();
        };
        return h('div', {class: 'gap-row'}, h('span', {class: 'gap-label'}, label), range, number);
    }

    function render(container) {
        const locked = state.mode === 'repair';
        container.append(
            h('div', {class: 'step-heading with-action'},
                h('h2', null, 'Layout settings', locked && info('Repair keeps the existing fade times and spacing.')),
                h('button', {type: 'button', disabled: locked, onclick: () => { layoutSettings.reset(); changed({structure: true}); }}, 'Reset defaults')),
            fadeCard(locked),
            h('section', {class: 'panel'},
                h('h3', null, 'Button spacing ', info('Layout units: one button is 1 unit wide and high. Zero places the buttons edge to edge.')),
                gapFields.map(field => gapRow(field, locked))));
    }

    registerStep({
        name: 'layout',
        order: 4,
        title: 'Layout',
        available: state => state.mode !== 'delete',
        render,
        errors: () => [layoutSettings.check()].filter(Boolean),
        summary: () => `${state.fadeTimes.length} fade times · Default ${state.fade} s · gaps ${state.spacing.columnGap} / ${state.spacing.rowGap} / ${state.spacing.allGap}`,
    });
})();
