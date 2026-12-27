// order: 2
(() => {
    const maxGroups = 8;
    let filter = '', draggingId = null;

    function toggleGroup(id) {
        if (state.groups.includes(id)) state.groups = state.groups.filter(group => group !== id);
        else {
            if (state.groups.length >= maxGroups) {
                status(`Choose at most ${maxGroups} groups.`, true);
                return;
            }
            state.groups.push(id);
            settings(id);
            state.editGroup = id;
        }
        changed({structure: true});
    }

    function moveGroup(index, direction) {
        const target = index + direction;
        if (target < 0 || target >= state.groups.length) return;
        [state.groups[index], state.groups[target]] = [state.groups[target], state.groups[index]];
        changed({structure: true});
    }

    function dropOn(targetId) {
        if (draggingId === null || draggingId === targetId) return;
        const from = state.groups.indexOf(draggingId), to = state.groups.indexOf(targetId);
        state.groups.splice(from, 1);
        state.groups.splice(to, 0, draggingId);
        draggingId = null;
        changed({structure: true});
    }

    const sourceLabel = {rgb: 'RGB', wheel: 'Wheel value', preset: 'Color presets'};

    function renderAvailable() {
        const term = filter.toLocaleLowerCase();
        const matches = session.groups.filter(group => `${group.id} ${group.name}`.toLocaleLowerCase().includes(term));
        $('#available').replaceChildren(...(matches.length
            ? matches.map(group => h('button', {
                type: 'button',
                class: 'chip',
                'aria-pressed': String(state.groups.includes(group.id)),
                onclick: () => toggleGroup(group.id),
            }, `${group.id} \xb7 ${group.name}`))
            : [h('p', {class: 'note'}, session.groups.length ? 'No matching groups.' : 'Create groups in MA2, then reopen the plugin.')]));
    }

    function groupRow(id, index) {
        const config = settings(id);
        const repair = state.mode === 'repair';
        const move = (text, label, direction) => h('button', {
            type: 'button',
            class: 'icon-button',
            'aria-label': `${label}: ${config.name}`,
            disabled: direction === -1 ? index === 0 : direction === 1 ? index === state.groups.length - 1 : false,
            onclick: () => direction ? moveGroup(index, direction) : toggleGroup(id),
        }, text);
        return h('li', {
            class: 'group-row',
            dataset: {id: String(id)},
            ondragover: event => { event.preventDefault(); event.dataTransfer.dropEffect = 'move'; },
            ondrop: event => { event.preventDefault(); dropOn(id); },
        },
        h('span', {
            class: 'drag-handle',
            draggable: true,
            title: 'Drag to reorder',
            'aria-hidden': 'true',
            ondragstart: event => {
                draggingId = id;
                event.dataTransfer.effectAllowed = 'move';
                event.dataTransfer.setData('text/plain', String(id));
                event.dataTransfer.setDragImage(event.target.closest('.group-row'), 12, 20);
                event.target.closest('.group-row').classList.add('dragging');
            },
            ondragend: event => { draggingId = null; event.target.closest('.group-row')?.classList.remove('dragging'); },
        }, '⠿'),
        h('span', {class: 'number'}, String(index + 1)),
        repair
            ? h('span', {class: 'row-name'}, config.name)
            : h('div', {class: 'row-details'},
                h('input', {value: config.name, maxLength: 32, 'aria-label': `Display name for Group ${id}`,
                    oninput: event => { config.name = event.target.value; changed(); }}),
                h('small', null, `Group ${id} \xb7 ${sourceLabel[config.source]}`)),
        move('↑', 'Move up', -1), move('↓', 'Move down', 1), move('\xd7', 'Remove', 0));
    }

    function render(container) {
        container.append(
            h('div', {class: 'step-heading'}, h('h2', null, 'Groups & row order', state.mode === 'repair' && info('Select the original groups of this picker, in their original order.'),
                state.mode === 'edit' && info('Executors are re-packed from the first executor in row order. Removing a group deletes its executor and sequence, and only works on pickers created with an ownership record.'))),
            h('div', {class: 'groups-layout'},
                h('div', {class: 'panel'},
                    h('label', {class: 'caption', for: 'search'}, 'Available groups'),
                    h('input', {id: 'search', class: 'search', type: 'search', placeholder: 'Find a group...', value: filter,
                        oninput: event => { filter = event.target.value; renderAvailable(); }}),
                    h('div', {id: 'available', class: 'chips'})),
                h('div', {class: 'panel'},
                    h('div', {class: 'panel-head'}, h('span', {class: 'caption'}, 'Selected rows'),
                        h('span', {class: 'caption'}, `${state.groups.length} / ${maxGroups}`)),
                    state.groups.length
                        ? h('ol', {class: 'group-rows'}, state.groups.map(groupRow))
                        : h('p', {class: 'empty'}, 'Choose a group on the left to add its row.'))));
        renderAvailable();
    }

    function errors() {
        if (!state.groups.length) return ['Choose at least one group.'];
        if (state.groups.length > maxGroups) return [`Choose at most ${maxGroups} groups.`];
        // Same safety rule as Delete: only pickers with an ownership record may lose rows.
        if (state.mode === 'edit' && !deletion.canDelete(state.layoutId) && originalGroups().some(id => !state.groups.includes(id))) {
            return ['Neither the show nor this computer has the ownership record of this picker, so its groups cannot be removed. Keep them, or create a new picker.'];
        }
        const names = state.groups.map(id => settings(id).name.trim());
        if (names.some(name => !name || new TextEncoder().encode(name).length > 64 || /[\x00-\x1f";{}\[\]]/.test(name))) {
            return ['Use short display names without quotes, brackets or semicolons.'];
        }
        if (new Set(names.map(name => name.toLocaleLowerCase())).size !== names.length) return ['Use a different display name for each row.'];
        const executor = executorError();
        return executor ? [executor] : [];
    }

    registerStep({
        name: 'groups',
        order: 2,
        title: 'Groups',
        // Repair with a saved definition reads its groups from it; only a picker without one asks for them.
        available: state => state.mode === 'create' || state.mode === 'edit' || state.mode === 'repair' && !hasDefinition(state.layoutId),
        render,
        errors,
        summary: () => {
            const names = state.groups.map(id => settings(id).name).join(' · ') || 'No groups selected';
            const original = originalGroups();
            if (state.mode !== 'edit') return names;
            const added = state.groups.filter(id => !original.includes(id)).map(id => settings(id).name);
            const removed = original.filter(id => !state.groups.includes(id)).map(groupName);
            const changes = [added.length && `added: ${added.join(', ')}`, removed.length && `removed: ${removed.join(', ')}`].filter(Boolean);
            return changes.length ? `${names} (${changes.join('; ')})` : names;
        },
    });
})();
