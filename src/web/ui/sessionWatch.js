// Detects that grandMA2 ended this session. The plugin writes a tiny image next to this page and deletes
// it when the session ends; the page cannot fetch (CSP), but it can load an image from the same folder.
const sessionWatch = (() => {
    const interval = 3000;
    let armed = false, failures = 0;

    function probe() {
        return new Promise(resolve => {
            const image = new Image();
            image.onload = () => resolve(true);
            image.onerror = () => resolve(false);
            // `session` is declared after the ui files load, so the name is built on first use.
            image.src = `the-picker-plugin-session-${session.session}.png?t=${Date.now()}`;
        });
    }

    function end() {
        if (state.ended) return;
        state.ended = true;
        armed = false;
        const dialog = $('#ended-dialog');
        dialog.oncancel = event => event.preventDefault();
        if (!dialog.open) dialog.showModal();
        if (session.review) objectReview.refresh();
        else refresh();
    }

    async function check() {
        if (!armed || document.hidden) return;
        failures = (await probe()) ? 0 : failures + 1;
        if (failures >= 2) end();
    }

    // Armed only after the first successful load: a preview or a browser that blocks file images never alarms.
    async function initialize() {
        if (!await probe()) return;
        armed = true;
        setInterval(check, interval);
        document.addEventListener('visibilitychange', check);
        window.addEventListener('focus', check);
    }

    return {initialize, end};
})();
