// Delete and Check & fix both start from the picker's creation record.
const deletion = (() => {
    function canDelete(id) {
        return (session.deletableLayouts || []).includes(id) && session.layouts.some(layout => layout.id === id);
    }

    function packet() {
        const id = state.deleteId;
        if (!Number.isInteger(id) || !canDelete(id)) {
            throw Error('This picker has no creation ownership record, so it cannot be checked or deleted.');
        }
        return {version: 3, session: session.session, mode: state.mode, repairId: id};
    }

    // Modes that only choose a picker: MA2 does the rest, so there are no groups, colors or preview.
    const active = () => state.mode === 'delete' || state.mode === 'check';

    return {canDelete, packet, active};
})();
