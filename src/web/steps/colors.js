// order: 3
(() => {
    const sourceHelp = {
        rgb: 'Automatic MA colors (ColorRGB1-3). Color wheels and amber/white channels are not touched.',
        wheel: 'Wheel percentage per color, 0-100. Empty is Off; zero is a valid value.',
        preset: 'Assign a Color Preset to each color, or Off to hide its button. For wheels, rings, RGBW/RGBA or several emitters use presets that contain only the intended attributes.',
    };

    const timingHelp = {
        buttons: 'This row uses the time chosen with the fade buttons.',
        instant: 'This row always changes at 0 s, whatever the fade buttons or Exec Time say. Use it for color wheels, which would otherwise cross every color in between.',
    };

    function presetSelect(config, column) {
        const pools = new Map();
        const options = [h('option', {value: '0'}, 'Off — no button')];
        if (config.presets[column] && !session.presets.some(preset => preset.id === config.presets[column])) {
            options.push(h('option', {value: String(config.presets[column])}, `Missing \xb7 4.${config.presets[column]}`));
        }
        for (const preset of [...session.presets].sort((a, b) => a.id - b.id)) {
            const first = Math.floor((preset.id - 1) / 16) * 16 + 1;
            if (!pools.has(first)) {
                pools.set(first, h('optgroup', {label: `Color pool \xb7 4.${first}–4.${first + 15}`}));
                options.push(pools.get(first));
            }
            pools.get(first).append(h('option', {value: String(preset.id)}, `4.${preset.id} \xb7 ${preset.name}`));
        }
        return h('select', {
            'aria-label': `${state.colors[column].name} preset for ${config.name}`,
            value: String(config.presets[column]),
            onchange: event => { config.presets[column] = Number(event.target.value); changed({structure: true}); },
        }, options);
    }

    // Slots read from the fixture, so a color the match missed can be picked by name.
    function slotSelect(config, column) {
        const slots = wheelMatch.slots(config);
        if (!slots.length) return null;
        const value = config.wheelValues[column];
        const current = slots.findIndex(slot => slot.value === value);
        return h('label', {class: 'field'}, 'Wheel slot', h('select', {
            'aria-label': `${state.colors[column].name} wheel slot for ${config.name}`,
            value: value < 0 ? 'off' : current < 0 ? 'custom' : String(current),
            onchange: event => {
                if (event.target.value === 'custom') return;
                config.wheelValues[column] = event.target.value === 'off' ? -1 : slots[Number(event.target.value)].value;
                changed({structure: true});
            },
        }, h('option', {value: 'off'}, 'Off — no button'), value >= 0 && current < 0 && h('option', {value: 'custom'}, `Custom \xb7 ${value}%`),
        slots.map((slot, index) => h('option', {value: String(index)}, `${slot.name} \xb7 ${slot.value}%`))));
    }

    // Fills the row from the fixture's own wheel; disabled with the reason when that is not possible.
    function detectButton(config) {
        const {reason} = wheelMatch.inspect(config.group);
        const suggestion = wheelMatch.suggest(config.group);
        return h('button', {type: 'button', class: 'secondary', disabled: !suggestion,
            'data-tip': reason || (suggestion ? 'Reads the color wheel of this group\u2019s fixtures and replaces every value in this row. Colors without a match are left Off.'
                : 'The wheel slots have no color names or colors. Choose Wheel value and pick a slot for each color.'), 'data-tip-side': 'left',
            onclick: () => {
                wheelMatch.fill(config, suggestion);
                changed({structure: true});
                status(`${suggestion.count} of ${state.colors.length} colors filled from ${suggestion.attribute}. Check them before saving.`);
            }}, 'Detect from fixture');
    }

    function wheelInput(config, column) {
        return h('label', {class: 'field'}, `${config.wheelAttribute} (%)`,
            h('input', {
                type: 'number', min: 0, max: 100, step: 'any', placeholder: 'Off',
                value: config.wheelValues[column] >= 0 ? String(config.wheelValues[column]) : '',
                'aria-label': `${state.colors[column].name} wheel percentage for ${config.name}`,
                oninput: event => {
                    config.wheelValues[column] = event.target.value.trim() === '' ? -1 : Number(event.target.value);
                    changed();
                },
            }));
    }

    // The right-column panel for the selected card: assignment plus the actions that touch one color.
    function renderInspector() {
        const color = columns.selected();
        const column = state.colors.indexOf(color);
        const config = state.editGroup === null ? null : settings(state.editGroup);
        const original = originalColors.get(color.key);
        const modified = original && (original.name !== color.name || original.rgb.some((value, index) => value !== color.rgb[index]));
        $('#side-panel').hidden = false;
        $('#side-panel').replaceChildren(
            h('h3', null, `Edit ${color.name}`),
            h('div', {class: 'inspector-head'}, h('span', {class: 'swatch large', style: {background: columns.css(color)}}),
                h('span', {class: 'inspector-where'}, config ? `${config.name} \xb7 Column ${column + 1}` : `Column ${column + 1}`)),
            !config ? h('p', {class: 'note'}, 'Select a group first.')
                : config.source === 'preset' ? h('div', {class: 'field'}, h('span', {class: 'caption'}, 'Assigned preset'), presetSelect(config, column))
                    : config.source === 'wheel' ? h('div', null, slotSelect(config, column), wheelInput(config, column))
                        : h('p', {class: 'note'}, 'Automatic RGB \u2013 nothing to assign.'),
            h('div', {class: 'inspector-actions'},
                h('button', {type: 'button', onclick: () => columns.edit(color)}, 'Edit color'),
                h('button', {type: 'button', disabled: !modified, title: 'Restore the original name and RGB color; keep row assignments',
                    onclick: () => { color.name = original.name; color.rgb = [...original.rgb]; changed({structure: true}); }}, 'Default')),
            );
    }

    // One scrolling row of group tabs; the arrows only exist while that side has hidden tabs.
    let tabObserver = null;

    function groupTabs() {
        const strip = h('div', {class: 'tabs', role: 'tablist', 'aria-label': 'Group'}, state.groups.map(id => h('button', {
            type: 'button', role: 'tab', class: 'tab', title: settings(id).name, 'aria-selected': String(id === state.editGroup),
            onclick: () => { state.editGroup = id; changed({structure: true}); },
        }, settings(id).name)));
        const arrow = (text, label, direction) => h('button', {type: 'button', class: 'tab-arrow ' + (direction < 0 ? 'before' : 'after'), 'aria-label': label, hidden: true,
            onclick: () => strip.scrollBy({left: direction * strip.clientWidth * 0.6, behavior: 'smooth'})}, text);
        const before = arrow('‹', 'Show previous groups', -1), after = arrow('›', 'Show next groups', 1);
        const update = () => {
            before.hidden = strip.scrollLeft <= 1;
            after.hidden = strip.scrollLeft + strip.clientWidth >= strip.scrollWidth - 1;
        };
        strip.onscroll = update;
        tabObserver?.disconnect();
        if (typeof ResizeObserver !== 'undefined') {
            tabObserver = new ResizeObserver(update);
            tabObserver.observe(strip);
        }
        // Keep the selected tab visible after a re-render or when a long name pushes it off screen.
        requestAnimationFrame(() => {
            strip.querySelector('[aria-selected="true"]')?.scrollIntoView({block: 'nearest', inline: 'nearest'});
            update();
        });
        return h('div', {class: 'tabs-wrap'}, before, strip, after);
    }

    function renderGrid() {
        const config = state.editGroup === null ? null : settings(state.editGroup);
        columns.render(config);
        $('#palette-count').textContent = `${state.colors.length} / 24 columns`;
    }

    function controls(config) {
        const sourceNote = sourceHelp[config.source];
        const option = (value, text) => h('option', {value}, text);
        return [
            h('div', {class: 'controls-row'},
                h('label', null, h('span', {class: 'label-row'}, 'Color source', info(sourceNote)), h('select', {
                    value: config.source,
                    onchange: event => { setSource(config, event.target.value); changed({structure: true}); },
                }, option('rgb', 'RGB – MA colors'), option('preset', 'Color presets – wheels / mixed'), option('wheel', 'Wheel value – percent'))),
                config.source === 'wheel' && h('label', null, 'Wheel attribute', h('select', {
                    value: config.wheelAttribute,
                    onchange: event => { config.wheelAttribute = event.target.value; changed({structure: true}); },
                }, option('Color1', 'Color1 \u2013 wheel 1'), option('Color2', 'Color2 \u2013 wheel 2'), option('Color3', 'Color3 \u2013 wheel 3'))),
                h('label', null, h('span', {class: 'label-row'}, 'Color change time', info(timingHelp[config.timing])), h('select', {
                    value: config.timing,
                    onchange: event => { config.timing = event.target.value; changed({structure: true}); },
                }, option('buttons', 'Follow fade buttons'), option('instant', 'Always instant'))),
                detectButton(config),
                h('button', {type: 'button', class: 'secondary', disabled: !rowCopy.canCopy(config), onclick: rowCopy.copy,
                    'data-tip': 'Copies this group\u2019s color source and all its assignments (including Off, and the wheel attribute) to every selected group.', 'data-tip-side': 'left'},
                'Apply to all groups')),
            state.mode === 'edit' && h('label', {class: 'check'},
                h('input', {type: 'checkbox', checked: config.refresh === 1, onchange: event => { config.refresh = event.target.checked ? 1 : 0; changed(); }}),
                'Refresh every enabled color in this row'),
        ];
    }

    function render(container) {
        if (!state.groups.includes(state.editGroup)) state.editGroup = state.groups[0] ?? null;
        const config = state.editGroup === null ? null : settings(state.editGroup);
        container.append(
            h('div', {class: 'step-heading'}, h('h2', null, 'Colors by group')),
            config
                ? groupTabs()
                : h('p', {class: 'empty'}, 'Choose at least one group in the previous step.'),
            ...(config ? controls(config).filter(Boolean) : []),
            h('div', {class: 'color-toolbar'},
                h('button', {type: 'button', class: 'link', disabled: state.colors.length >= 24, onclick: () => columns.edit(null)}, '+ Add color'),
                h('span', {class: 'count'}, h('span', {id: 'palette-count', class: 'caption'}), info('Drag cards to reorder the columns for every group.', 'left'))),
            h('div', {id: 'colors', class: 'color-grid'}));
        renderGrid();
        renderInspector();
    }

    function errors() {
        for (const id of state.groups) {
            const row = settings(id), name = row.name.trim();
            if (row.source === 'preset') {
                if (!row.presets.some(preset => preset > 0)) return [`Enable at least one color in ${name}.`];
                if (row.presets.some(preset => preset !== 0 && !session.presets.some(item => item.id === preset))) {
                    return [`Assign existing Color Presets or Off in ${name}.`];
                }
            }
            if (row.source === 'wheel') {
                if (!['Color1', 'Color2', 'Color3'].includes(row.wheelAttribute)) return ['Choose a valid wheel attribute.'];
                if (row.wheelValues.length !== state.colors.length || row.wheelValues.some(value => !Number.isFinite(value) || value !== -1 && (value < 0 || value > 100))) return [`Use wheel percentages from 0 to 100, or leave Off in ${name}.`];
                if (!row.wheelValues.some(value => value >= 0)) return [`Enable at least one wheel color in ${name}.`];
            }
        }
        return [];
    }

    registerStep({
        name: 'colors',
        order: 3,
        title: 'Colors',
        // Repair and Delete never edit colors; Repair takes them from the saved definition.
        available: state => state.mode === 'create' || state.mode === 'edit',
        render,
        // Value edits (wheel percent, name) only need the cards redrawn, not the inspector the user is typing in.
        refresh: renderGrid,
        errors,
        summary: () => {
            const instant = state.groups.map(settings).filter(row => row.timing === 'instant').map(row => row.name);
            return `${state.colors.length} columns · ${disabledAssignments().length} disabled assignments${instant.length ? ` · Instant: ${instant.join(', ')}` : ''}`;
        },
    });
})();
