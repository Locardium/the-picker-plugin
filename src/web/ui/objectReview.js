// Page shown instead of the wizard when MA2 finds picker objects that differ from what the plugin created.
const objectReview = (() => {
    const kinds = {Layout: 'Layout', Executor: 'Executors', Sequence: 'Sequences', Macro: 'Macros', Image: 'Images'};
    const statuses = {changed: 'Changed', missing: 'Missing', unreadable: 'Unreadable'};
    const intros = {
        check: 'Nothing changes until you apply your choices.',
        edit: 'Settle these before MA2 applies your edit.',
        repair: 'Settle these before MA2 repairs the picker.',
        delete: 'Settle these before the picker is deleted. MA2 asks for a final confirmation afterwards.',
    };
    const choices = new Map();

    const kindOf = object => object.address.split(' ')[0];
    // Edit and Repair build these again every time, so a hand-made change to them does not last.
    const rebuilt = object => ['Layout', 'Macro', 'Image'].includes(kindOf(object));

    // What an action means depends on the object and on what MA2 does next, so the text says the outcome.
    function describeAction(object, action) {
        const deleting = session.review.context === 'delete';
        if (action === 'recreate') return ['Recreate', 'Put it back as the plugin made it. Your change is lost.'];
        if (action === 'release') {
            if (object.status === 'missing') return ['Forget it', 'It stays out of the show and the plugin stops looking for it.'];
            return ['Keep it apart', 'It stays in the show as it is. Delete will not remove it.'];
        }
        if (deleting) return ['Delete it anyway', 'It is deleted with the picker, including your change.'];
        if (rebuilt(object) && session.review.context !== 'check') return ['Replace it', 'MA2 rebuilds it now. Your change is lost.'];
        return ['Accept change', rebuilt(object) ? 'Your version stays until the next Edit or Repair, which rebuilds it.' : 'Your version becomes part of the picker.'];
    }

    function objectRow(object) {
        const name = `choice-${object.address}`;
        return h('li', {class: 'review-object'},
            h('div', {class: 'review-object-text'},
                h('strong', null, object.name || object.address),
                h('span', {class: 'caption'}, `${object.name ? `${object.address} \xb7 ` : ''}${statuses[object.status]}`),
                object.details.map(detail => h('span', null, detail))),
            h('div', {class: 'review-choices', role: 'radiogroup', 'aria-label': `What to do with ${object.address}`}, object.actions.map(action => {
                const [title, effect] = describeAction(object, action);
                return h('label', {class: 'review-choice'},
                    h('input', {type: 'radio', name, checked: choices.get(object.address) === action,
                        onchange: () => { choices.set(object.address, action); choose(); }}),
                    h('span', null, h('strong', null, title), h('span', {class: 'caption'}, effect)));
            })));
    }

    // One button per action every object of the group offers with the same meaning.
    function bulkButtons(objects) {
        if (objects.length < 2) return null;
        const titles = new Map();
        for (const object of objects) {
            for (const action of object.actions) {
                const [title] = describeAction(object, action);
                titles.set(title, [...(titles.get(title) || []), [object, action]]);
            }
        }
        const shared = [...titles].filter(([, entries]) => entries.length > 1);
        return h('div', {class: 'review-bulk'}, shared.map(([title, entries]) => h('button', {type: 'button', class: 'ghost', onclick: () => {
            for (const [object, action] of entries) choices.set(object.address, action);
            render();
        }}, `${title}: ${entries.length === objects.length ? 'all' : `${entries.length} of ${objects.length}`}`)));
    }

    function render() {
        const {layout, context, objects} = session.review;
        $('#step').replaceChildren(
            h('div', {class: 'step-heading'}, h('h2', null, `Layout ${layout}: ${objects.length} object${objects.length === 1 ? '' : 's'} to review`)),
            h('p', null, `${objects.length === 1 ? 'This object is' : 'These objects are'} different from what the plugin created. ${intros[context]}`),
            ...Object.entries(kinds).map(([kind, title]) => {
                const group = objects.filter(object => kindOf(object) === kind);
                return group.length ? h('section', {class: 'panel'},
                    h('div', {class: 'review-kind'}, h('h3', null, title), bulkButtons(group)),
                    h('ul', {class: 'review-objects'}, group.map(objectRow))) : '';
            }));
        choose();
    }

    function refresh() {
        const pending = session.review.objects.length - choices.size;
        $('#next').disabled = state.busy || state.ended || pending > 0;
    }

    // Choosing replaces whatever message was showing; refresh alone keeps the one from saving.
    function choose() {
        const pending = session.review.objects.length - choices.size;
        status(pending ? `${pending} left to choose.` : '');
        refresh();
    }

    function packet() {
        return {version: 3, session: session.session, mode: 'fix',
            decisions: session.review.objects.map(object => ({address: object.address, action: choices.get(object.address)}))};
    }

    function initialize() {
        $('.app').classList.add('reviewing');
        $('.title-sub').textContent = '/ Review objects';
        $('#next').textContent = 'Apply choices';
        $('#next').onclick = () => saveConfiguration(packet);
        // With a single possible outcome there is nothing to decide.
        for (const object of session.review.objects) if (object.actions.length === 1) choices.set(object.address, object.actions[0]);
        render();
    }

    return {initialize, refresh};
})();
