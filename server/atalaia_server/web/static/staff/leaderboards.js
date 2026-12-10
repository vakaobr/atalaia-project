// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: AGPL-3.0-or-later
//
// The field's event leaderboards (RFC 0000 increment 12; PRF-24, KUD-*), for its admin and gm, on the API
// api/leaderboards.py:
//   - GET /api/v1/fields/{field}/leaderboards lists the field's boards (staff see the unpublished ones too);
//   - POST /api/v1/fields/{field}/leaderboards {title, metrics, starts_at, ends_at | scheduled_game_id, public,
//     publish} makes one; PATCH /api/v1/leaderboards/{id} {published, public} publishes, hides or changes it;
//     DELETE /api/v1/leaderboards/{id} removes it with its rows;
//   - GET /api/v1/leaderboards/{id} shows a board's rows: call signs and numbers, never a photo;
//   - GET, PUT /api/v1/fields/{field}/profile-settings: the field's switches for kudos and leaderboards (admin).
// The page holds no rule: the server decides, and every refusal is shown in words.

import { $, api, boot, clear, el, enable, errorText, fieldApi, fillRows, status, t, when, zonedIso } from './staff.js';

const METRICS = ['games_played', 'wins', 'losses', 'draws', 'time_played_ms', 'respawns', 'heals_received',
    'tags_lost', 'tags_recovered', 'vip_extractions', 'money_collected', 'money_deposited', 'chrono_passes',
    'kudos_received'];
const MAX_METRICS = 4;

let ctx = null;
let busy = false;

async function guarded(work) {
    if (busy) return;
    busy = true;
    try {
        await work();
    } catch (err) {
        status(errorText(err), 'error');
    } finally {
        busy = false;
    }
}

function metricName(name) {
    return t(`lb_metric_${name}`);
}

function stateText(board) {
    const parts = [board.frozen ? t('lb_state_frozen') : t('lb_state_live'),
        board.published ? t('lb_state_published') : t('lb_state_draft')];
    if (board.public) parts.push(t('lb_state_public'));
    return parts.join(', ');
}

function value(name, n) {
    if (name === 'time_played_ms') return `${Math.round(n / 60000)} ${t('lb_minutes')}`;
    return String(n);
}

async function show(board) {
    const data = await api('GET', `/api/v1/leaderboards/${encodeURIComponent(board.id)}`);
    $('lb-detail').hidden = false;
    $('lb-detail-title').textContent = data.title;
    $('lb-detail-note').textContent = t('lb_hidden_count', { n: data.hidden_count });
    const head = clear($('lb-rows-head'));
    head.append(el('th', { scope: 'col', text: t('lb_rank') }), el('th', { scope: 'col', text: t('lb_call_sign') }),
        ...data.metrics.map((m) => el('th', { scope: 'col', text: metricName(m) })));
    fillRows($('lb-rows'), data.rows.map((r) => [String(r.rank), r.call_sign,
        ...data.metrics.map((m) => value(m, r.values[m] || 0))]));
    $('lb-rows').hidden = data.rows.length === 0;
    $('lb-rows-none').hidden = data.rows.length > 0;
}

async function setPublished(board, published) {
    await api('PATCH', `/api/v1/leaderboards/${encodeURIComponent(board.id)}`, { published });
    status(t('saved'), 'ok');
    await load();
}

async function remove(board) {
    if (!window.confirm(t('lb_delete_confirm', { name: board.title }))) return;
    await api('DELETE', `/api/v1/leaderboards/${encodeURIComponent(board.id)}`);
    $('lb-detail').hidden = true;
    status(t('saved'), 'ok');
    await load();
}

async function load() {
    const data = await api('GET', fieldApi('/leaderboards'));
    $('lb-disabled').hidden = data.enabled;
    const list = data.boards;
    fillRows($('boards'), list.map((b) => [b.title,
        `${when(b.starts_at, ctx.zone)} - ${when(b.ends_at, ctx.zone)}`,
        b.metrics.map(metricName).join(', '), stateText(b),
        el('span', { class: 'actions' },
            el('button', { type: 'button', text: t('lb_view'), 'aria-label': `${t('lb_view')}: ${b.title}`,
                onclick: () => guarded(() => show(b)) }), ' ',
            el('button', { type: 'button', text: b.published ? t('lb_unpublish') : t('lb_publish'),
                'aria-label': `${b.published ? t('lb_unpublish') : t('lb_publish')}: ${b.title}`,
                onclick: () => guarded(() => setPublished(b, !b.published)) }), ' ',
            el('button', { type: 'button', class: 'danger', text: t('delete'), 'aria-label': `${t('delete')}: ${b.title}`,
                onclick: () => guarded(() => remove(b)) }))]));
    $('boards').hidden = list.length === 0;
    $('boards-none').hidden = list.length > 0;
}

async function loadGames() {
    let games = [];
    try {
        games = await api('GET', fieldApi('/scheduled-games'));
    } catch (err) {
        return;
    }
    const select = $('lb-game');
    for (const g of games) {
        select.append(el('option', { value: g.id, text: `${g.title} (${when(g.starts_at, ctx.zone)})` }));
    }
}

async function create(event) {
    event.preventDefault();
    const metrics = METRICS.filter((m) => $(`lb-m-${m}`).checked);
    if (metrics.length < 1 || metrics.length > MAX_METRICS) {
        status(t('e_bad_metrics'), 'error');
        return;
    }
    const body = { title: $('lb-name-input').value.trim(), metrics, public: $('lb-public').checked,
        publish: $('lb-publish').checked };
    if ($('lb-game').value) body.scheduled_game_id = $('lb-game').value;
    const starts = zonedIso($('lb-starts').value, ctx.zone);
    const ends = zonedIso($('lb-ends').value, ctx.zone);
    if (starts) body.starts_at = starts;
    if (ends) body.ends_at = ends;
    await guarded(async () => {
        await api('POST', fieldApi('/leaderboards'), body);
        $('lb-form').reset();
        status(t('saved'), 'ok');
        await load();
    });
}

async function switches() {
    const section = $('lb-switches');
    if (!ctx.roles.has('admin')) return;
    const data = await api('GET', fieldApi('/profile-settings'));
    section.hidden = false;
    $('sw-kudos').checked = data.kudos_enabled;
    $('sw-boards').checked = data.leaderboards_enabled;
    const form = $('lb-sw-form');
    enable(form);
    form.addEventListener('submit', (event) => {
        event.preventDefault();
        guarded(async () => {
            await api('PUT', fieldApi('/profile-settings'),
                { kudos_enabled: $('sw-kudos').checked, leaderboards_enabled: $('sw-boards').checked });
            status(t('saved'), 'ok');
            await load();
        });
    });
}

async function main() {
    ctx = await boot();
    if (!ctx) return;
    const list = $('lb-metric-list');
    for (const m of METRICS) {
        list.append(el('input', { type: 'checkbox', id: `lb-m-${m}` }), ' ',
            el('label', { for: `lb-m-${m}`, text: metricName(m) }), ' ');
    }
    try {
        await load();
    } catch (err) {
        status(errorText(err), 'error');
        return;
    }
    await loadGames();
    const form = $('lb-form');
    enable(form);
    form.addEventListener('submit', create);
    guarded(switches);
}

main();
