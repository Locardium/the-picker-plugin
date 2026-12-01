const $ = selector => document.querySelector(selector);

const svgNamespace = 'http://www.w3.org/2000/svg';
const svgTags = new Set(['svg', 'path', 'circle', 'rect', 'line', 'polyline', 'polygon', 'g']);

// h('button', {class: 'primary', onclick: save}, 'Save'): props with an "on" prefix are event
// properties; other props set the DOM property when it exists, else the attribute. `value` is
// applied after the children so it also works on <select>.
function h(tag, props, ...children) {
    const isSvg = svgTags.has(tag);
    const node = isSvg ? document.createElementNS(svgNamespace, tag) : document.createElement(tag);
    let value;
    for (const [key, prop] of Object.entries(props || {})) {
        if (prop === undefined || prop === null || prop === false) continue;
        if (key === 'value') value = prop;
        else if (key === 'class') node.setAttribute('class', prop);
        else if (key === 'style' && typeof prop === 'object') Object.assign(node.style, prop);
        else if (key === 'dataset') Object.assign(node.dataset, prop);
        else if (key.startsWith('on') && typeof prop === 'function') node[key] = prop;
        else if (!isSvg && !key.includes('-') && key in node && key !== 'list' && key !== 'form') node[key] = prop;
        else node.setAttribute(key, prop === true ? '' : String(prop));
    }
    const append = child => {
        if (Array.isArray(child)) child.forEach(append);
        else if (child !== undefined && child !== null && child !== false) node.append(child);
    };
    children.forEach(append);
    if (value !== undefined) node.value = value;
    return node;
}

// Small "i" badge whose text shows as a CSS-only tooltip (the [data-tip] rules in the stylesheet).
// It is focusable so keyboard users get the same text. side: which way the bubble extends;
// pos "below" is for badges near the top edge of a scrolling column.
function info(text, side = 'right', pos = 'above') {
    return h('span', {class: 'info', tabindex: 0, role: 'note', 'aria-label': text, 'data-tip': text, 'data-tip-side': side, 'data-tip-pos': pos}, 'i');
}
