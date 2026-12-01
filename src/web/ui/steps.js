// Registry of wizard steps. Each file in web/steps/ calls registerStep() while the script loads;
// configurator.js reads the sorted list once everything has been registered.
const steps = [];

function registerStep(step) {
    for (const key of ['name', 'title']) {
        if (typeof step[key] !== 'string' || !step[key]) throw Error(`Step needs a "${key}" string.`);
    }
    if (!Number.isInteger(step.order)) throw Error(`Step "${step.name}" needs an integer order.`);
    for (const key of ['available', 'render', 'errors']) {
        if (typeof step[key] !== 'function') throw Error(`Step "${step.name}" needs a "${key}" function.`);
    }
    if (steps.some(other => other.name === step.name)) throw Error(`Duplicate step name "${step.name}".`);
    if (steps.some(other => other.order === step.order)) throw Error(`Step "${step.name}" repeats order ${step.order}.`);
    steps.push(step);
    steps.sort((a, b) => a.order - b.order);
}
