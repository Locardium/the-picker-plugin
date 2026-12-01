const deletion = (() => {
    function canDelete(id) {
        return (session.deletableLayouts || []).includes(id) && session.layouts.some(layout => layout.id === id);
    }

    function packet() {
        const id = state.deleteId;
        if (!Number.isInteger(id) || !canDelete(id)) {
            throw Error('This picker has no verified creation ownership record. Deletion is blocked.');
        }
        return {version: 3, session: session.session, mode: 'delete', repairId: id};
    }

    return {canDelete, packet};
})();
