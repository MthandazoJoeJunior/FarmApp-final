/// The agronomist's content editor at /admin. Plain HTML + JS, no build step.
/// The admin token is typed in and kept in sessionStorage; every call sends it
/// as `Authorization: Bearer ...`.
const adminPageHtml = r'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Easy Farm content</title>
<style>
  :root { --green:#2E7D32; --bg:#f6f8f4; --fg:#1b1f1a; --muted:#5b6358; --line:#d7ddd2; }
  body { font-family: system-ui, sans-serif; margin:0; background:var(--bg); color:var(--fg); }
  header { background:var(--green); color:#fff; padding:12px 16px; }
  main { max-width: 1100px; margin: 0 auto; padding: 16px; display:grid; gap:16px; }
  section { background:#fff; border:1px solid var(--line); border-radius:12px; padding:16px; }
  textarea { width:100%; min-height: 420px; font-family: ui-monospace, monospace; font-size: 13px; box-sizing:border-box; }
  button { background:var(--green); color:#fff; border:0; border-radius:8px; padding:8px 14px; cursor:pointer; margin: 4px 4px 4px 0; }
  button.secondary { background:#fff; color:var(--green); border:1px solid var(--green); }
  table { border-collapse: collapse; width:100%; font-size: 14px; }
  td, th { border-bottom:1px solid var(--line); padding:6px; text-align:left; }
  .muted { color:var(--muted); font-size: 13px; }
  .ok { color: var(--green); } .bad { color: #b3261e; white-space: pre-wrap; }
  input[type=password], input[type=text] { padding:8px; border:1px solid var(--line); border-radius:8px; }
</style>
</head>
<body>
<header><strong>Easy Farm</strong> · content admin</header>
<main>
  <section>
    <label>Admin token <input id="token" type="password" size="40"></label>
    <button onclick="saveToken()">Use token</button>
    <span id="spend" class="muted"></span>
  </section>
  <section>
    <h2>Published content</h2>
    <p class="muted">Edit a file, save it as a draft (it is checked), then publish. Phones download new versions the next time the app starts.</p>
    <table id="files"><tr><td class="muted">Enter the token to load.</td></tr></table>
  </section>
  <section>
    <h2>Editor: <span id="current">none</span></h2>
    <textarea id="editor" spellcheck="false"></textarea>
    <div>
      <button onclick="saveDraft()">Save draft</button>
      <input id="note" type="text" placeholder="What changed? (optional)" size="40">
      <button onclick="publish()">Publish</button>
    </div>
    <div id="msg"></div>
  </section>
  <section>
    <h2>Spreadsheet import (FAQ, experts)</h2>
    <p class="muted">Export the sheet as CSV. FAQ columns: id, question, answer, tags, crop, route, source_file, source_page.
      Expert columns: id, type, name, office, province, district, phone, whatsapp, email, hours, source.
      The import becomes a draft; publish it above.</p>
    <select id="importName"><option>faq</option><option>experts</option></select>
    <input id="csv" type="file" accept=".csv,text/csv">
    <button onclick="importCsv()">Import as draft</button>
  </section>
  <section>
    <h2>Labels to map</h2>
    <p class="muted">Disease-provider labels that are not in disease_label_map yet.</p>
    <table id="unmapped"></table>
  </section>
</main>
<script>
let current = null;
const $ = (id) => document.getElementById(id);
const token = () => sessionStorage.getItem('ef_admin') || '';
function saveToken() { sessionStorage.setItem('ef_admin', $('token').value); load(); }
async function call(method, path, body, type) {
  const res = await fetch(path, { method, headers: { 'Authorization': 'Bearer ' + token(), 'Content-Type': type || 'application/json' }, body });
  const text = await res.text();
  let json = null; try { json = JSON.parse(text); } catch (_) {}
  if (!res.ok) throw new Error((json && json.error && json.error.message) || text);
  return json;
}
function show(ok, text) { $('msg').className = ok ? 'ok' : 'bad'; $('msg').textContent = text; }
function esc(s) { return String(s).replace(/[&<>"]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c])); }
async function load() {
  try {
    const data = await call('GET', '/admin/api/content');
    const files = data.manifest.files || {};
    $('files').innerHTML = '<tr><th>File</th><th>Revision</th><th>Published</th><th>Draft</th><th></th></tr>' +
      data.names.map(n => { const f = files[n] || {}; return '<tr><td>' + esc(n) + '</td><td>' + (f.revision || '-') + '</td><td class="muted">' +
        esc(f.published_at || '') + '</td><td>' + (data.drafts.includes(n) ? 'yes' : '') + '</td><td>' +
        '<button class="secondary" onclick="edit(\'' + n + '\', false)">Edit</button>' +
        (data.drafts.includes(n) ? '<button class="secondary" onclick="edit(\'' + n + '\', true)">Open draft</button>' : '') + '</td></tr>'; }).join('');
    const spend = await call('GET', '/admin/api/spend');
    $('spend').textContent = 'AI spend this month: $' + spend.month_usd.toFixed(2) + ' of $' + spend.cap_usd.toFixed(2);
    const unmapped = await call('GET', '/admin/api/review/unmapped');
    $('unmapped').innerHTML = '<tr><th>When</th><th>Crop</th><th>Labels</th></tr>' +
      unmapped.slice(-50).reverse().map(u => '<tr><td class="muted">' + esc(u.at) + '</td><td>' + esc(u.crop) + '</td><td>' + esc(u.labels.join(', ')) + '</td></tr>').join('');
  } catch (e) { show(false, e.message); }
}
async function edit(name, draft) {
  try {
    const json = await call('GET', '/admin/api/content/' + name + (draft ? '?draft=1' : ''));
    current = name; $('current').textContent = name + (draft ? ' (draft)' : '');
    $('editor').value = JSON.stringify(json, null, 2); show(true, '');
  } catch (e) { show(false, e.message); }
}
async function saveDraft() {
  if (!current) return show(false, 'Open a file first.');
  try { JSON.parse($('editor').value); } catch (e) { return show(false, 'Not valid JSON: ' + e.message); }
  try { await call('PUT', '/admin/api/content/' + current, $('editor').value); show(true, 'Draft saved and checked.'); load(); }
  catch (e) { show(false, e.message); }
}
async function publish() {
  if (!current) return show(false, 'Open a file first.');
  if (!confirm('Publish ' + current + ' to every phone?')) return;
  try { const m = await call('POST', '/admin/api/content/' + current + '/publish?note=' + encodeURIComponent($('note').value)); show(true, 'Published revision ' + m.files[current].revision + '.'); load(); }
  catch (e) { show(false, e.message); }
}
async function importCsv() {
  const f = $('csv').files[0]; if (!f) return show(false, 'Choose a CSV file.');
  try { const r = await call('POST', '/admin/api/import/' + $('importName').value, await f.text(), 'text/csv'); show(true, 'Imported ' + r.rows + ' rows as a draft.'); load(); }
  catch (e) { show(false, e.message); }
}
if (token()) { $('token').value = token(); load(); }
</script>
</body>
</html>
''';
