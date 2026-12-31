// HO assessment: timed, marked, one question at a time. Depends on game.js helpers ($, go, tone, mmss, shuffle, clamp).
'use strict';
const XKEY = 'codeblue.exam.v1', XLOG = 'codeblue.examlog.v1';
let E = null, xRec = null;
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const xStore = { get(k) { try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; } }, set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }, del(k) { try { localStorage.removeItem(k); } catch (e) {} } };
const itemMax = it => it.k === 'text' ? it.max : it.k === 'multi' ? it.opts.filter(o => o[1] === 1).length : it.k === 'single' ? 2 : 1;
const EXAM_TOTAL = EXAM.reduce((a, s) => a + s.items.reduce((b, it) => b + itemMax(it), 0), 0);
const EXAM_COUNT = EXAM.reduce((a, s) => a + s.items.length, 0);

/* ---------- start screen ---------- */
function examHome() {
  const saved = xStore.get(XKEY);
  if (saved && !saved.done) { E = saved; E.flags.reload++; return examShow(); }
  E = null; examGuard(false);
  $('xBody').innerHTML = `
    <p>A timed clinical assessment for House Officers: <b>${EXAM.length} stations, ${EXAM_COUNT} questions, ${EXAM_TOTAL} marks, ${EXAM_MIN} minutes</b>. Each station is a patient who changes as you manage them.</p>
    <div class="howto"><b>Rules</b><ul>
      <li>One question at a time. Once you submit an answer you cannot go back.</li>
      <li>"Select all" questions: every correct action scores, every wrong one loses a mark, and dangerous actions are recorded as <b>critical errors</b>.</li>
      <li>Written questions: type your answer, or use the microphone where your browser supports it. Short notes are fine — list the key points.</li>
      <li>The timer does not stop. At ${EXAM_MIN}:00 the paper is submitted automatically.</li>
      <li>Copying, printing and leaving this window are blocked or logged, and your name is watermarked on every screen.</li></ul></div>
    <label class="xl">Full name<input id="xName" autocomplete="off" maxlength="60" placeholder="Dr …"></label>
    <label class="xl">Posting / group (optional)<input id="xGroup" autocomplete="off" maxlength="40" placeholder="e.g. ETD, Group 3"></label>
    <label class="chk xd"><input type="checkbox" id="xAgree"> I will answer on my own and will not copy, photograph or share these questions.</label>
    <p id="xErr" class="fb bad"></p>
    <div class="row"><button class="btn ghost" id="xAssessor">Assessor</button><button class="btn ghost" data-go="home">Back</button><button class="btn go" id="xStart">Start assessment</button></div>`;
  $('xStart').onclick = () => {
    const name = $('xName').value.trim();
    if (name.length < 3) return $('xErr').textContent = 'Please enter your full name.';
    if (!$('xAgree').checked) return $('xErr').textContent = 'Please tick the declaration.';
    const order = [];
    EXAM.forEach((s, si) => { let idx = s.items.map((_, i) => i); if (s.shuffle) idx = shuffle(idx); idx.forEach(ii => order.push([si, ii])); });
    E = { name, group: $('xGroup').value.trim(), t0: Date.now(), order, pos: 0, ans: [], flags: { away: 0, shot: 0, copy: 0, reload: 0 }, done: false, lang: 'en-US' };
    xStore.set(XKEY, E); examShow();
  };
  $('xAssessor').onclick = examAssessor;
}

/* ---------- question screen ---------- */
function examShow() {
  if (E.done) return examResult(E);
  examGuard(true);
  const [si, ii] = E.order[E.pos], st = EXAM[si], it = st.items[ii];
  const first = E.pos === 0 || E.order[E.pos - 1][0] !== si;
  let body = '';
  if (it.k === 'text') {
    const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    body = `<textarea id="xText" rows="6" placeholder="Type your answer in point form…" spellcheck="false" autocomplete="off"></textarea>
      <div class="xvoice">${SR ? `<button class="btn sm" id="xMic">● Voice answer</button><button class="btn sm ghost" id="xLang">${E.lang === 'ms-MY' ? 'BM' : 'EN'}</button>` : ''}<span id="xMicMsg">${SR ? 'Speak clearly; check the text before you submit.' : 'Voice input is not available in this browser — please type.'}</span></div>`;
  } else if (it.k === 'triage') {
    body = `<div class="tags t3">${[['red', 'ZON MERAH', 'Critical'], ['yellow', 'ZON KUNING', 'Semi-critical'], ['green', 'ZON HIJAU', 'Non-critical']].map(t => `<button class="tg ${t[0]}" data-x="${t[0]}"><b>${t[1]}</b><small>${t[2]}</small></button>`).join('')}</div>`;
  } else {
    const idx = shuffle(it.opts.map((_, i) => i));
    body = `<p class="note">${it.k === 'multi' ? 'Select ALL that apply. Wrong choices lose marks.' : 'Choose the ONE best answer.'}</p><div class="xopts">${idx.map(i => `<label><input type="${it.k === 'multi' ? 'checkbox' : 'radio'}" name="xo" value="${i}"><span>${it.opts[i][0]}</span></label>`).join('')}</div>`;
  }
  $('xBody').innerHTML = `
    <div class="xbar"><div><small>CANDIDATE</small><b>${esc(E.name)}</b></div><div><small>STATION</small><b>${si + 1}/${EXAM.length}</b></div><div><small>QUESTION</small><b>${E.pos + 1}/${EXAM_COUNT}</b></div><div><small>TIME LEFT</small><b id="xClock">--:--</b></div></div>
    <div class="cas ${first ? 'new' : ''}"><small class="xst">STATION ${si + 1} · ${st.title.toUpperCase()}</small><p class="xstem">${st.stem}</p>${it.u ? `<p class="xupd"><b>Update:</b> ${it.u}</p>` : ''}</div>
    <p class="xq">${it.q} <small>[${itemMax(it)} mark${itemMax(it) > 1 ? 's' : ''}]</small></p>${body}
    <p id="xErr" class="fb bad"></p>
    ${it.k === 'triage' ? '' : '<div class="row"><button class="btn go" id="xNext">Submit answer →</button></div>'}`;
  $('xWater').textContent = Array(60).fill(`${E.name} · ${new Date(E.t0).toLocaleString()}`).join('     ');
  if (it.k === 'triage') $('xBody').querySelector('.tags').onclick = e => { const b = e.target.closest('[data-x]'); if (b) examSubmit(b.dataset.x); };
  else $('xNext').onclick = () => {
    if (it.k === 'text') { const v = $('xText').value.trim(); if (!v && !$('xNext').dataset.sure) { $('xNext').dataset.sure = 1; return $('xErr').textContent = 'Your answer is empty. Press submit again to leave it blank.'; } examSubmit(v); }
    else { const sel = [...document.querySelectorAll('[name=xo]:checked')].map(i => +i.value); if (!sel.length && !$('xNext').dataset.sure) { $('xNext').dataset.sure = 1; return $('xErr').textContent = 'Nothing selected. Press submit again to skip.'; } examSubmit(sel); }
  };
  if ($('xMic')) { $('xMic').onclick = examMic; $('xLang').onclick = () => { E.lang = E.lang === 'ms-MY' ? 'en-US' : 'ms-MY'; $('xLang').textContent = E.lang === 'ms-MY' ? 'BM' : 'EN'; examMicStop(); }; }
  scrollTo(0, 0); examClock();
}
function examSubmit(v) {
  examMicStop();
  E.ans[E.pos] = { v, at: Math.round((Date.now() - E.t0) / 1000) }; E.pos++;
  if (E.pos >= E.order.length) return examFinish();
  xStore.set(XKEY, E); examShow();
}
function examFinish(timeout) {
  examMicStop(); E.done = true; E.timeout = !!timeout; E.secs = Math.min(EXAM_MIN * 60, Math.round((Date.now() - E.t0) / 1000));
  const log = xStore.get(XLOG) || []; log.push(E); xStore.set(XLOG, log.slice(-40)); xStore.del(XKEY);
  examGuard(false); examResult(E);
}
function examClock() {
  if (!E || E.done) return;
  const left = EXAM_MIN * 60 - (Date.now() - E.t0) / 1000, c = $('xClock');
  if (left <= 0) return examFinish(true);
  if (c) { c.textContent = mmss(left); c.style.color = left < 300 ? 'var(--red)' : ''; }
}
setInterval(() => { if (screen === 'exam') examClock(); }, 500);

/* ---------- voice ---------- */
function examMic() {
  const SR = window.SpeechRecognition || window.webkitSpeechRecognition, msg = $('xMicMsg'), btn = $('xMic');
  if (xRec) return examMicStop();
  try {
    const r = new SR(); r.lang = E.lang; r.continuous = true; r.interimResults = true; const ta = $('xText'); let base = ta.value ? ta.value.replace(/\s*$/, ' ') : '';
    r.onresult = ev => { let fin = '', tmp = ''; for (let i = ev.resultIndex; i < ev.results.length; i++) (ev.results[i].isFinal ? (fin += ev.results[i][0].transcript + ' ') : (tmp += ev.results[i][0].transcript)); base += fin; ta.value = base + tmp; };
    r.onerror = ev => { msg.textContent = ['not-allowed', 'service-not-allowed', 'audio-capture'].includes(ev.error) ? 'Voice input is unavailable here (microphone not permitted). Please type your answer.' : 'Voice error: ' + ev.error + '. You can keep typing.'; };
    r.onend = () => { xRec = null; if (btn.isConnected) { btn.textContent = '● Voice answer'; btn.classList.remove('rec'); } };
    r.start(); xRec = r; btn.textContent = '■ Stop'; btn.classList.add('rec'); msg.textContent = 'Listening…';
  } catch (e) { msg.textContent = 'Voice input is unavailable here. Please type your answer.'; }
}
function examMicStop() { if (xRec) { try { xRec.stop(); } catch (e) {} xRec = null; } }

/* ---------- integrity: deterrents and logging (a web page cannot stop a phone camera) ---------- */
let xGuardOn = false;
function examGuard(on) { xGuardOn = on; document.body.classList.toggle('xlock', on); if (!on) $('xCover').classList.remove('on'); }
const xFlag = k => { if (xGuardOn && E && !E.done) { E.flags[k]++; xStore.set(XKEY, E); } };
['copy', 'cut', 'paste', 'contextmenu', 'dragstart'].forEach(ev => document.addEventListener(ev, e => { if (xGuardOn) { e.preventDefault(); if (ev !== 'contextmenu' && ev !== 'dragstart') xFlag('copy'); } }));
document.addEventListener('visibilitychange', () => { if (xGuardOn && document.hidden) { xFlag('away'); $('xCover').classList.add('on'); } });
addEventListener('blur', () => { if (xGuardOn) { xFlag('away'); $('xCover').classList.add('on'); } });
$('xCover').onclick = () => $('xCover').classList.remove('on');
const xShotKey = e => e.key === 'PrintScreen' || ((e.ctrlKey || e.metaKey) && ['p', 's'].includes(e.key.toLowerCase())) || (e.metaKey && e.shiftKey && ['3', '4', '5', 's'].includes(e.key.toLowerCase()));
['keydown', 'keyup'].forEach(ev => addEventListener(ev, e => { if (xGuardOn && xShotKey(e)) { e.preventDefault(); if (ev === 'keyup' || e.key !== 'PrintScreen') { xFlag('shot'); $('xCover').classList.add('on'); } } }, true));

/* ---------- marking ---------- */
function markItem(it, a) {
  const max = itemMax(it), v = a ? a.v : null;
  if (it.k === 'text') {
    const t = String(v || '').toLowerCase(), hits = it.rub.map(r => new RegExp(r[1], 'i').test(t));
    return { max, auto: Math.min(max, hits.filter(Boolean).length), hits, crit: [] };
  }
  if (it.k === 'triage') return { max, auto: v === it.a ? 1 : 0, crit: v && v !== it.a && it.a === 'red' ? ['Under-triaged a critical patient: ' + it.q] : [] };
  const sel = Array.isArray(v) ? v : [], crit = sel.filter(i => it.opts[i][1] === -1).map(i => it.opts[i][0]);
  if (it.k === 'single') return { max, auto: sel.length && it.opts[sel[0]][1] === 1 ? 2 : 0, crit };
  const good = sel.filter(i => it.opts[i][1] === 1).length, bad = sel.length - good;
  return { max, auto: clamp(good - bad - crit.length, 0, max), crit };
}
function markAll(A) {
  const per = EXAM.map(s => ({ title: s.title, got: 0, max: 0 })), crit = []; let got = 0;
  A.order.forEach(([si, ii], p) => { const m = markItem(EXAM[si].items[ii], A.ans[p]), g = A.adj && A.adj[p] != null ? A.adj[p] : m.auto; per[si].got += g; per[si].max += m.max; got += g; m.crit.forEach(c => crit.push(c)); });
  const pct = Math.round(got / EXAM_TOTAL * 100);
  return { per, crit, got, pct, band: pct >= 80 && !crit.length ? 'Cemerlang · Distinction' : pct >= 60 && crit.length <= 2 ? 'Lulus · Pass' : pct >= 60 ? 'Borderline · too many critical errors' : 'Perlu ulang · Needs remediation' };
}
const xRef = A => { let h = 5381; for (const c of A.name + A.t0 + JSON.stringify(A.ans)) h = (h * 33 ^ c.charCodeAt(0)) >>> 0; return h.toString(36).toUpperCase().padStart(6, '0').slice(-6); };
function xSummary(A) {
  const m = markAll(A);
  return `CODE BLUE — HO ASSESSMENT\nName: ${A.name}${A.group ? ' (' + A.group + ')' : ''}\nDate: ${new Date(A.t0).toLocaleString()}\nTime used: ${mmss(A.secs)} of ${EXAM_MIN}:00${A.timeout ? ' (timed out)' : ''}\nMarks: ${m.got}/${EXAM_TOTAL} (${m.pct}%) — ${m.band}\n`
    + m.per.map(p => `  ${p.title}: ${p.got}/${p.max}`).join('\n') + `\nCritical errors: ${m.crit.length}\nIntegrity: left window ${A.flags.away}×, screenshot/print keys ${A.flags.shot}×, copy/paste ${A.flags.copy}×, reloads ${A.flags.reload}×\nRef: ${xRef(A)}`;
}

/* ---------- candidate result (no marking scheme shown) ---------- */
function examResult(A) {
  const m = markAll(A), stat = (l, v) => `<div><small>${l}</small><b>${v}</b></div>`;
  $('xWater').textContent = '';
  $('xBody').innerHTML = `<h3>Assessment submitted${A.timeout ? ' — time expired' : ''}</h3>
    <div class="dstats">${stat('CANDIDATE', esc(A.name))}${stat('MARKS', m.got + '/' + EXAM_TOTAL)}${stat('PERCENT', m.pct + '%')}${stat('TIME USED', mmss(A.secs))}${stat('CRITICAL ERRORS', m.crit.length)}${stat('REF', xRef(A))}</div>
    <p class="xband">${m.band}</p>
    <table class="xtab"><tr><th>Station</th><th>Marks</th></tr>${m.per.map(p => `<tr><td>${p.title}</td><td>${p.got}/${p.max}</td></tr>`).join('')}</table>
    <p class="note">Written answers are marked automatically against key points and will be reviewed by your assessor, who may adjust the marks. The marking scheme is not shown here. Show this screen to your assessor or send them the summary.</p>
    <p id="xErr" class="fb"></p>
    <div class="row"><button class="btn ghost" id="xAssessor">Assessor</button><button class="btn ghost" id="xCopy">Copy summary</button><button class="btn go" data-go="home">Finish</button></div>`;
  $('xCopy').onclick = async () => { try { await navigator.clipboard.writeText(xSummary(A)); $('xErr').className = 'fb good'; $('xErr').textContent = 'Summary copied. Paste it to your assessor.'; } catch (e) { $('xErr').className = 'fb'; $('xErr').innerHTML = `<textarea rows="9" readonly>${esc(xSummary(A))}</textarea>`; } };
  $('xAssessor').onclick = examAssessor;
}

/* ---------- assessor: PIN, attempts on this device, full marking sheet with adjustable marks ---------- */
function examAssessor() {
  $('xBody').innerHTML = `<h3>Assessor access</h3><label class="xl">Assessor PIN<input id="xPinBox" type="password" inputmode="numeric" autocomplete="off" maxlength="12"></label><p id="xErr" class="fb bad"></p>
    <div class="row"><button class="btn ghost" id="xBack">Back</button><button class="btn go" id="xPinGo">Open</button></div>`;
  $('xBack').onclick = examHome;
  $('xPinGo').onclick = () => { if ($('xPinBox').value !== EXAM_PIN) return $('xErr').textContent = 'Wrong PIN.'; examList(); };
}
function examList() {
  const log = xStore.get(XLOG) || [];
  $('xBody').innerHTML = `<h3>Attempts saved on this device</h3>${log.length ? `<table class="xtab"><tr><th>Name</th><th>Date</th><th>Marks</th><th>Critical</th><th>Flags</th><th></th></tr>${log.map((A, i) => { const m = markAll(A); return `<tr><td>${esc(A.name)}</td><td>${new Date(A.t0).toLocaleString()}</td><td>${m.got}/${EXAM_TOTAL} (${m.pct}%)</td><td>${m.crit.length}</td><td>${A.flags.away + A.flags.shot + A.flags.copy + A.flags.reload}</td><td><button class="btn sm" data-open="${i}">Open</button></td></tr>`; }).reverse().join('')}</table>` : '<p class="note">No attempts yet. Attempts are stored only in this browser, on this device.</p>'}
    <div class="row"><button class="btn ghost" id="xBack">Back</button></div>`;
  $('xBack').onclick = examHome;
  $('xBody').querySelectorAll('[data-open]').forEach(b => b.onclick = () => examSheet(+b.dataset.open));
}
function examSheet(li) {
  const log = xStore.get(XLOG) || [], A = log[li]; A.adj = A.adj || {};
  const draw = () => {
    const m = markAll(A); let h = `<h3>${esc(A.name)}${A.group ? ' · ' + esc(A.group) : ''} — ${m.got}/${EXAM_TOTAL} (${m.pct}%) · ${m.band}</h3>
      <p class="note">${new Date(A.t0).toLocaleString()} · time used ${mmss(A.secs)}${A.timeout ? ' (timed out)' : ''} · left window ${A.flags.away}× · screenshot/print keys ${A.flags.shot}× · copy/paste ${A.flags.copy}× · reloads ${A.flags.reload}× · ref ${xRef(A)}</p>`;
    if (m.crit.length) h += `<div class="xcrit"><b>Critical errors (${m.crit.length})</b><ul>${m.crit.map(c => `<li>${c}</li>`).join('')}</ul></div>`;
    let cur = -1;
    A.order.forEach(([si, ii], p) => {
      const it = EXAM[si].items[ii], a = A.ans[p], mk = markItem(it, a), v = a ? a.v : null;
      if (si !== cur) { cur = si; h += `<h3>Station ${si + 1} · ${EXAM[si].title}</h3>`; }
      h += `<div class="xitem"><p class="xq">${it.q}</p>`;
      if (it.k === 'text') h += `<p class="xans">${v ? esc(v) : '<i>(blank)</i>'}</p><ul class="xrub">${it.rub.map((r, i) => `<li class="${mk.hits[i] ? 'y' : 'n'}">${mk.hits[i] ? '✓' : '○'} ${r[0]}</li>`).join('')}</ul>`;
      else if (it.k === 'triage') h += `<p class="xans">Answered: ${v ? v.toUpperCase() : '(none)'} · Correct: ${it.a.toUpperCase()}</p>`;
      else h += `<ul class="xrub">${it.opts.map((o, i) => { const s = Array.isArray(v) && v.includes(i); return `<li class="${o[1] === 1 ? 'y' : o[1] === -1 ? 'd' : 'n'}">${s ? '☑' : '☐'} ${o[0]}${o[1] === 1 ? ' — correct' : o[1] === -1 ? ' — DANGEROUS' : ' — wrong'}</li>`; }).join('')}</ul>`;
      h += `<p class="xmk">Auto mark ${mk.auto}/${mk.max} · Assessor mark <input type="number" min="0" max="${mk.max}" step="0.5" data-adj="${p}" value="${A.adj[p] != null ? A.adj[p] : mk.auto}"> / ${mk.max}</p></div>`;
    });
    h += `<p id="xErr" class="fb"></p><div class="row"><button class="btn ghost" id="xBack">All attempts</button><button class="btn ghost" id="xCopy">Copy summary</button><button class="btn ghost" id="xDel">Delete attempt</button></div>`;
    $('xBody').innerHTML = h;
    $('xBack').onclick = examList;
    $('xCopy').onclick = async () => { try { await navigator.clipboard.writeText(xSummary(A)); $('xErr').className = 'fb good'; $('xErr').textContent = 'Summary copied.'; } catch (e) { $('xErr').innerHTML = `<textarea rows="9" readonly>${esc(xSummary(A))}</textarea>`; } };
    $('xDel').onclick = () => { if ($('xDel').dataset.sure) { log.splice(li, 1); xStore.set(XLOG, log); examList(); } else { $('xDel').dataset.sure = 1; $('xDel').textContent = 'Press again to delete'; } };
    $('xBody').querySelectorAll('[data-adj]').forEach(inp => inp.onchange = () => { const p = +inp.dataset.adj, mx = +inp.max; A.adj[p] = clamp(parseFloat(inp.value) || 0, 0, mx); xStore.set(XLOG, log); const y = scrollY; draw(); scrollTo(0, y); });
  };
  draw();
}
