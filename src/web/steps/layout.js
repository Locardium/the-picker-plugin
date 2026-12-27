// order: 4
(() => {
    const maxTimes = 12;
    const gapFields = [['columnGap', 'Horizontal gap'], ['rowGap', 'Vertical gap'], ['allGap', 'ALL row gap']];

    const scopeHelp = {
        colors: 'Each button sets the fade of the next color changes only. The color macros run Goto Cue … Fade <time> on the picker’s executors, so positions, dimmer and every other executor keep their own timing. Groups set to Always instant in Colors ignore these buttons.',
        show: 'Each button runs On SpecialMaster 2.3 and SpecialMaster 2.3 At <time>: the Exec Time master, which overrides the cue timing of every executor in the show (colors, positions, sequences). Executors with Exec Time disabled in their options keep their own timing. Building the picker never touches Exec Time, so no button starts lit. Groups set to Always instant in Colors ignore Exec Time.',
    };

    function scopeRow() {
        const option = (value, text) => h('option', {value}, text);
        return h('div', {class: 'controls-row'},
            h('label', null, h('span', {class: 'label-row'}, 'Buttons control', info(scopeHelp[state.fadeScope])), h('select', {
                value: state.fadeScope,
                disabled: state.mode === 'repair',
                onchange: event => { layoutSettings.setScope(event.target.value); changed({structure: true}); },
            }, option('colors', 'Only colors – picker Goto fade'), option('show', 'Whole show – Exec Time master'))));
    }

    function fadeCard() {
        const add = () => {
            const message = layoutSettings.addTime($('#new-fade').value);
            if (message) { status(message, true); return; }
            changed({structure: true});
            $('#new-fade').focus();
        };
        return h('section', {class: 'panel'},
            h('h3', null, 'Fade buttons ', info(state.fadeScope === 'colors'
                ? 'The yellow chip is the starting fade. These buttons also appear in the MA2 layout and set the fade for the next color changes. Up to 12 times, 0-60 seconds.'
                : 'These buttons appear in the MA2 layout and set the Exec Time master. The yellow chip is only the fade stored in the color cues, used while Exec Time is off. Up to 12 times, 0-60 seconds.')),
            scopeRow(),
            h('p', {class: 'note'}, scopeHelp[state.fadeScope]),
            h('div', {class: 'chips', role: 'group', 'aria-label': 'Fade times'}, state.fadeTimes.map(time => h('span',
                {class: 'chip fade-chip' + (time === Number(state.fade) ? ' selected' : '')},
                h('button', {type: 'button', class: 'chip-main', 'aria-pressed': String(time === Number(state.fade)),
                    onclick: () => { state.fade = String(time); changed({structure: true}); }}, `${time} s`),
                h('button', {type: 'button', class: 'chip-remove', 'aria-label': `Remove fade time ${time} seconds`,
                    disabled: state.fadeTimes.length === 1,
                    onclick: () => { layoutSettings.removeTime(time); changed({structure: true}); }}, '\xd7')))),
            h('div', {class: 'fade-add'},
                h('input', {id: 'new-fade', type: 'number', min: 0, max: 60, step: '0.001', placeholder: 'Seconds', 'aria-label': 'New fade time',
                    value: state.pendingFade,
                    oninput: event => { state.pendingFade = event.target.value; },
                    onkeydown: event => { if (event.key === 'Enter') add(); }}),
                h('button', {type: 'button', disabled: state.fadeTimes.length >= maxTimes, onclick: add}, '+ Add time'),
                h('span', {class: 'caption'}, `${state.fadeTimes.length} / ${maxTimes}`)));
    }

    // Slider and number box edit the same state value; each updates the other in place so typing keeps focus.
    function gapRow([key, label]) {
        const typed = Number(state.spacing[key]);
        const range = h('input', {type: 'range', min: 0, max: 10, step: '0.05', 'aria-label': `${label} slider`,
            value: String(Number.isFinite(typed) ? Math.min(10, Math.max(0, typed)) : 0)});
        const number = h('input', {type: 'number', min: 0, max: 10, step: '0.05', 'aria-label': label, value: state.spacing[key]});
        range.oninput = () => { number.value = range.value; state.spacing[key] = range.value; changed(); };
        number.oninput = () => {
            state.spacing[key] = number.value;
            if (Number.isFinite(Number(number.value)) && number.value.trim() !== '') range.value = number.value;
            changed();
        };
        return h('div', {class: 'gap-row'}, h('span', {class: 'gap-label'}, label), range, number);
    }

    function render(container) {
        container.append(
            h('div', {class: 'step-heading with-action'},
                h('h2', null, 'Layout settings'),
                h('button', {type: 'button', onclick: () => { layoutSettings.reset(); changed({structure: true}); }}, 'Reset defaults')),
            fadeCard(),
            h('section', {class: 'panel'},
                h('h3', null, 'Button spacing ', info('Layout units: one button is 1 unit wide and high. Zero places the buttons edge to edge.')),
                gapFields.map(gapRow)));
    }

    registerStep({
        name: 'layout',
        order: 4,
        title: 'Layout',
        available: state => state.mode === 'create' || state.mode === 'edit',
        render,
        errors: () => [layoutSettings.check()].filter(Boolean),
        summary: () => `${state.fadeScope === 'show' ? 'Exec Time' : 'Color'} fade · ${state.fadeTimes.length} times · Default ${state.fade} s · gaps ${state.spacing.columnGap} / ${state.spacing.rowGap} / ${state.spacing.allGap}`,
    });
})();
