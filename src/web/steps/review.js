// order: 5
(() => {
    const maxNamedColors = 3;

    // Every message the other steps would reject, once each, with the step that can fix it.
    function problems() {
        const seen = new Set(), list = [];
        for (const step of steps.filter(step => step.name !== 'review')) {
            for (const message of stepErrors(step)) {
                if (seen.has(message)) continue;
                seen.add(message);
                list.push({step, message});
            }
        }
        return list;
    }

    const sentence = names => names.length > 1 ? `${names.slice(0, -1).join(', ')} and ${names.at(-1)}` : names[0];

    // One warning per group, so eight rows never produce more than eight lines.
    function warnings() {
        if (state.mode === 'repair' || deletion.active()) return [];
        const byGroup = new Map();
        for (const {group, color} of disabledAssignments()) byGroup.set(group, [...(byGroup.get(group) || []), color]);
        return [...byGroup].map(([group, colors]) => {
            const extra = colors.length - maxNamedColors;
            const subject = extra > 0 ? `${colors.slice(0, maxNamedColors).join(', ')} and ${extra} more are` : `${sentence(colors)} ${colors.length > 1 ? 'are' : 'is'}`;
            return `${subject} disabled for ${group}`;
        });
    }

    const edit = (step, label) => h('button', {type: 'button', class: 'link', 'aria-label': `${label} ${step.title}`, onclick: () => goTo(step.name)}, `${label} ↗`);

    function validation(list) {
        const row = (kind, icon, text, step) => h('li', {class: kind}, h('span', {class: 'mark', 'aria-hidden': 'true'}, icon), h('span', null, text), step && edit(step, 'Fix'));
        return h('section', {class: 'panel'}, h('h3', null, 'Validation'), h('ul', {class: 'validation-list'},
            list.length ? list.map(({step, message}) => row('invalid', '✗', message, step))
                : row('valid', '✓', state.mode === 'delete' ? 'The picker can be deleted' : state.mode === 'check' ? 'The picker can be checked' : 'Groups and preset references validated'),
            warnings().map(text => row('warning', '⚠', text))));
    }

    function sidePanel() {
        const deleting = state.mode === 'delete';
        $('#side-panel').hidden = false;
        $('#side-panel').replaceChildren(h('h3', null, 'After saving'), h('ol', {class: 'after-steps'},
            h('li', null, 'Return to grandMA2.'),
            h('li', null, 'It finds the file in a few seconds. There is nothing to press.'),
            h('li', null, deleting ? 'MA2 verifies every object and shows the final confirmation. If some changed, you review them first.'
                : state.mode === 'check' ? 'MA2 compares every object. If some changed, a new page opens to review them.'
                : 'Confirm the summary, then verify the generated layout.')));
    }

    function render(container) {
        const deleting = state.mode === 'delete';
        const destination = stepByName('destination');
        const risk = riskSummary();
        container.append(h('div', {class: 'review'},
            h('div', {class: 'step-heading'}, h('h2', null, 'Review & Save')),
            risk && h('div', {class: `warning-banner ${risk.kind}`, role: 'alert'}, risk.lines.map(line => h('p', null, line))),
            state.mode === 'repair' && h('div', {class: 'notice'}, h('p', null, 'Repair rebuilds the layout, macros, images, links and labels. It keeps the existing color cues, enabled colors and fade times.')),
            deletion.active()
                ? [h('article', {class: 'summary-card'}, h('div', {class: 'summary-text'}, h('strong', null, destination.title), h('span', null, destination.summary(state))), edit(destination, 'Edit')),
                    deleting && deletionSummary()]
                : h('div', {class: 'summary-cards'}, steps.filter(step => step.name !== 'review' && step.available(state)).map(step => h('article', {class: 'summary-card'},
                    h('div', {class: 'summary-text'}, h('strong', null, step.title), h('span', null, step.summary(state))), edit(step, 'Edit')))),
            validation(problems())));
        sidePanel();
    }

    registerStep({
        name: 'review',
        order: 5,
        title: 'Review & Save',
        available: () => true,
        render,
        errors: () => problems().map(problem => problem.message),
    });
})();
