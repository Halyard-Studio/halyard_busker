'use strict';

// Displays what client/ui.lua sends. All text goes in through textContent,
// so player names and item labels can never inject markup.

const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'halyard_core';
const MAX_TOASTS = 4;
const TOAST_FADE_MS = 200;
const DEFAULT_TOAST_MS = 5000;

const toasts = document.getElementById('toasts');
const menu = document.getElementById('menu');
const menuTitle = document.getElementById('menu-title');
const menuSubtitle = document.getElementById('menu-subtitle');
const menuItems = document.getElementById('menu-items');
const menuHint = document.getElementById('menu-hint');

// The open menu: { id, items, selected }, or null.
let open = null;

function post(name, body) {
    return fetch(`https://${RESOURCE}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
    }).catch(() => {});
}

function element(tag, className, text) {
    const node = document.createElement(tag);
    node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
}

function showToast({ message, kind, duration }) {
    while (toasts.children.length >= MAX_TOASTS) toasts.firstChild.remove();
    const toast = element('div', `toast toast--${kind}`, message);
    toasts.append(toast);
    setTimeout(() => {
        toast.classList.add('toast--leaving');
        setTimeout(() => toast.remove(), TOAST_FADE_MS);
    }, duration || DEFAULT_TOAST_MS);
}

function firstEnabled() {
    return open.items.findIndex((item) => !item.disabled);
}

function paintSelection() {
    [...menuItems.children].forEach((row, index) => {
        const selected = index === open.selected;
        row.classList.toggle('item--selected', selected);
        if (selected) row.scrollIntoView({ block: 'nearest' });
    });
}

function select(index) {
    open.selected = index;
    paintSelection();
}

function buildRow(item, index) {
    const row = element('li', item.disabled ? 'item item--disabled' : 'item');
    const text = element('span', 'item-text', item.label);
    if (item.description) text.append(element('span', 'item-description', item.description));
    row.append(text);
    if (item.detail) row.append(element('span', 'item-detail', item.detail));
    if (!item.disabled) {
        row.addEventListener('mouseenter', () => select(index));
        row.addEventListener('click', () => choose(index));
    }
    return row;
}

function openMenu(data) {
    open = { id: data.id, items: data.items, selected: -1 };
    menuTitle.textContent = data.title;
    menuSubtitle.textContent = data.subtitle || '';
    menuSubtitle.hidden = !data.subtitle;
    menuHint.textContent = data.hint;
    menuItems.replaceChildren(...data.items.map(buildRow));
    menu.hidden = false;
    select(firstEnabled());
}

function closeMenu(id) {
    if (!open || open.id !== id) return;
    open = null;
    menu.hidden = true;
}

// Lua rows count from 1.
function choose(index) {
    post('menuSelect', { id: open.id, index: index + 1 });
}

function move(step) {
    const count = open.items.length;
    let index = open.selected;
    for (let tries = 0; tries < count; tries++) {
        index = (index + step + count) % count;
        if (!open.items[index].disabled) {
            select(index);
            return;
        }
    }
}

document.addEventListener('keydown', (event) => {
    if (!open || event.repeat && event.key === 'Enter') return;
    switch (event.key) {
        case 'ArrowDown': move(1); break;
        case 'ArrowUp': move(-1); break;
        case 'Enter':
            if (open.selected >= 0) choose(open.selected);
            break;
        case 'Escape':
        case 'Backspace':
            post('menuClose', { id: open.id });
            break;
        default: return;
    }
    event.preventDefault();
});

window.addEventListener('message', ({ data }) => {
    if (data.action === 'toast') showToast(data);
    else if (data.action === 'openMenu') openMenu(data);
    else if (data.action === 'closeMenu') closeMenu(data.id);
});

post('ready', {});
