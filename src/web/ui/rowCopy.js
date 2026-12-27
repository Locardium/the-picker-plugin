const rowCopy = (() => {
    function canCopy(config) {
        return state.mode !== 'repair' && state.groups.length >= 2 && ['preset', 'wheel'].includes(config?.source);
    }

    function copy() {
        if (state.mode === 'repair' || !state.groups.includes(state.editGroup) || state.groups.length < 2) return;
        const source = settings(state.editGroup);
        if (!['preset', 'wheel'].includes(source.source)) return;
        if (source.source === 'preset' && source.presets.some(id => id > 0 && !session.presets.some(preset => preset.id === id))) {
            status('Choose existing presets or Off before copying.', true);
            return;
        }
        if (source.source === 'wheel' && source.wheelValues.some(value => !Number.isFinite(value) || value !== -1 && (value < 0 || value > 100))) {
            status('Use wheel percentages from 0 to 100, or Off, before copying.', true);
            return;
        }
        for (const id of state.groups) {
            if (id === state.editGroup) continue;
            const target = settings(id);
            setSource(target, source.source);
            if (source.source === 'preset') target.presets = [...source.presets];
            else {
                target.wheelAttribute = source.wheelAttribute;
                target.wheelValues = [...source.wheelValues];
            }
        }
        changed({structure: true});
        status(`${source.source === 'wheel' ? 'Wheel attribute and percentages' : 'Color presets'} applied from ${source.name} to all selected groups, including Off colors.`);
    }

    return {canCopy, copy};
})();
