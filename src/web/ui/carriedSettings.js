// Settings remembered from another show, or from this one before Save As: keep them or start clean.
const carriedSettings = (() => {
    const defaultExecutor = '1.101';
    const storageKey = 'tppw-carried-answer';
    // MA2 only stores these settings when a picker is built, so the answer is remembered here until then.
    const question = () => JSON.stringify([session.showId, session.carriedFrom]);

    function savedAnswer() {
        try {
            const saved = JSON.parse(localStorage.getItem(storageKey));
            return saved?.question === question() ? saved.answer : null;
        } catch { return null; }
    }

    function remember(answer) {
        try { localStorage.setItem(storageKey, JSON.stringify({question: question(), answer})); } catch {}
    }

    function discard() {
        state.groups = [];
        state.rows = new Map();
        state.editGroup = null;
        state.executor = defaultExecutor;
        state.layoutId = session.layouts[0]?.id ?? 0;
        renderStep();
        refresh();
    }

    function ask() {
        // carriedFrom is only sent when the saved settings do not belong to the open show.
        if (typeof session.carriedFrom !== 'string') return;
        const answer = savedAnswer();
        if (answer === 'discard') discard();
        if (answer) return;
        const dialog = $('#carried-dialog');
        const source = session.carriedFrom ? `"${session.carriedFrom}"` : 'an earlier session';
        $('#carried-message').textContent = `The saved groups, row settings and executor come from ${source}, and the open show is "${session.showName}".`;
        $('#keep-carried').onclick = () => { remember('keep'); dialog.close(); };
        $('#discard-carried').onclick = () => { remember('discard'); discard(); dialog.close(); };
        dialog.oncancel = event => event.preventDefault();
        dialog.showModal();
    }

    return {ask};
})();
