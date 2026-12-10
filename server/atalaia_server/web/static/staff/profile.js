// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: AGPL-3.0-or-later
//
// The player's profile page (staff_pages.py; RFC 0000 increment 9, decisions PRF-3 to PRF-5, PRO-*), on the API
// api/profile.py:
//   - GET /api/v1/me/profile says the call sign, whether staff cleared one, the photo's details and the switches;
//   - PATCH /api/v1/me/profile {call_sign} sets the call sign (null removes it) and {kudos_receive, kudos_give,
//     leaderboard_opt_in} the switches: 409 call_sign_taken, 422 bad_call_sign and call_sign_required;
//   - PUT /api/v1/me/profile/photo?acknowledged=<the box> sends the file as the body with its type;
//     DELETE /api/v1/me/profile/photo removes it; GET /api/v1/profiles/<id>/photo shows it back (as a data: URL,
//     because the content security policy allows no blob: images).
// The page holds no rule: the server decides, and every refusal is shown in words.

import { $, ApiError, api, boot, enable, errorText, has, status, t, when } from './staff.js';

let working = false;
let current = null;

function fail(err) {
    if (err instanceof ApiError && err.code === 'not_authenticated') return;
    status(errorText(err), 'error');
}

/** Runs one action at a time, its refusal shown in words. */
async function guarded(work) {
    if (working) return false;
    working = true;
    try {
        await work();
        return true;
    } catch (err) {
        fail(err);
        return false;
    } finally {
        working = false;
    }
}

function submit(id, handler) {
    const form = $(id);
    enable(form);
    form.addEventListener('submit', (event) => {
        event.preventDefault();
        guarded(handler);
    });
}

function dataUrl(blob) {
    return new Promise((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(String(reader.result));
        reader.onerror = () => reject(reader.error);
        reader.readAsDataURL(blob);
    });
}

async function showPhoto(profile) {
    const img = $('prof-photo-img');
    const photo = profile.photo;
    $('prof-photo-current').textContent = photo
        ? t('prof_photo_current', { type: photo.content_type, w: photo.width, h: photo.height, bytes: photo.bytes })
        : t('prof_photo_none');
    $('photo-remove').hidden = !photo;
    img.hidden = true;
    if (!photo) return;
    try {
        const blob = await api('GET', `/api/v1/profiles/${encodeURIComponent(profile.user_id)}/photo`, undefined, { blob: true });
        img.src = await dataUrl(blob);
        img.hidden = false;
    } catch (err) {
        img.hidden = true;  // the details above still say a photo is kept
    }
}

async function show(profile) {
    current = profile;
    $('prof-cs-current').textContent = profile.call_sign
        ? t('prof_cs_current', { call_sign: profile.call_sign }) : t('prof_cs_none');
    $('cs-input').value = profile.call_sign || '';
    $('cs-clear').hidden = !profile.call_sign;
    const cleared = $('prof-cleared');
    cleared.hidden = !(profile.call_sign_cleared_at && !profile.call_sign);
    if (!cleared.hidden) cleared.textContent = t('prof_cs_cleared', { when: when(profile.call_sign_cleared_at) });
    $('sw-receive').checked = Boolean(profile.kudos_receive);
    $('sw-give').checked = Boolean(profile.kudos_give);
    $('sw-board').checked = Boolean(profile.leaderboard_opt_in);
    await showPhoto(profile);
}

async function reload() {
    await show(await api('GET', '/api/v1/me/profile'));
}

async function saveCallSign() {
    status('');
    const text = $('cs-input').value;
    await show(await api('PATCH', '/api/v1/me/profile', { call_sign: text }));
    status(t('prof_cs_saved'), 'ok');
}

async function clearCallSign() {
    if (!window.confirm(t('prof_cs_remove_confirm'))) return;
    status('');
    await show(await api('PATCH', '/api/v1/me/profile', { call_sign: null }));
    status(t('prof_cs_removed'), 'ok');
}

async function uploadPhoto() {
    status('');
    const file = $('photo-file').files && $('photo-file').files[0];
    if (!file) {
        $('photo-file').focus();
        status(t('prof_photo_choose'), 'error');
        return;
    }
    await api('PUT', `/api/v1/me/profile/photo?acknowledged=${$('photo-ack').checked ? 'true' : 'false'}`, file,
        { type: file.type });
    $('photo-file').value = '';
    $('photo-ack').checked = false;
    await reload();
    status(t('prof_photo_saved'), 'ok');
}

async function removePhoto() {
    if (!window.confirm(t('prof_photo_remove_confirm'))) return;
    status('');
    await api('DELETE', '/api/v1/me/profile/photo');
    await reload();
    status(t('prof_photo_removed'), 'ok');
}

async function saveSwitches() {
    status('');
    await show(await api('PATCH', '/api/v1/me/profile', {
        kudos_receive: $('sw-receive').checked, kudos_give: $('sw-give').checked,
        leaderboard_opt_in: $('sw-board').checked,
    }));
    status(t('prof_sw_saved'), 'ok');
}

async function main() {
    const ctx = await boot();
    if (!ctx) return;
    $('account-link').setAttribute('aria-current', 'page');
    try {
        await reload();
    } catch (err) {
        fail(err);
        return;
    }
    submit('cs-form', saveCallSign);
    submit('photo-form', uploadPhoto);
    submit('sw-form', saveSwitches);
    $('cs-clear').addEventListener('click', () => guarded(clearCallSign));
    $('photo-remove').addEventListener('click', () => guarded(removePhoto));
}

main();
