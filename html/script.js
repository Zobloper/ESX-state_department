/* ─── State Department passport NUI ─── */

const $ = (id) => document.getElementById(id);
const stage = $('stage');
const book  = $('book');

/* ---------- ICAO 9303 machine-readable zone ---------- */
function charVal(c){
  if (c >= '0' && c <= '9') return c.charCodeAt(0) - 48;
  if (c >= 'A' && c <= 'Z') return c.charCodeAt(0) - 55; // A=10 … Z=35
  return 0; // '<'
}
function checkDigit(str){
  const w = [7, 3, 1];
  let sum = 0;
  for (let i = 0; i < str.length; i++) sum += charVal(str[i]) * w[i % 3];
  return String(sum % 10);
}
function pad(str, len){ return (str + '<'.repeat(len)).slice(0, len); }
function clean(str){ return (str || '').toUpperCase().replace(/[^A-Z0-9]/g, '<'); }

// Best-effort YYMMDD from a messy DOB string, or from a unix timestamp.
function toYYMMDD(value){
  if (typeof value === 'number'){
    const d = new Date(value * 1000);
    return d.toISOString().slice(2,10).replace(/-/g,'');
  }
  const s = String(value || '');
  const iso = s.match(/^(\d{4})-(\d{2})-(\d{2})/);
  if (iso) return iso[1].slice(2) + iso[2] + iso[3];
  const parts = s.split(/[/.\-]/).filter(Boolean);
  if (parts.length === 3){
    let year = parts.find(p => p.length === 4) || parts[2];
    const rest = parts.filter(p => p !== year);
    let mm = rest[0], dd = rest[1];
    if (parseInt(mm,10) > 12){ const t = mm; mm = dd; dd = t; } // looks like DD/MM
    return year.slice(-2) + String(mm).padStart(2,'0') + String(dd).padStart(2,'0');
  }
  return '900101';
}

function buildMRZ(d){
  const surname = clean(d.lastname);
  const given   = clean(d.firstname);
  let l1 = 'P<USA' + surname + '<<' + given;
  l1 = pad(l1, 44);

  const passNo = pad(clean(d.passport_number), 9);
  const passCd = checkDigit(passNo);
  const dob    = toYYMMDD(d.dob);
  const dobCd  = checkDigit(dob);
  const sex    = (d.sex === 'F' || d.sex === 'M') ? d.sex : '<';
  const exp    = toYYMMDD(d.expiry_ts || '');
  const expCd  = checkDigit(exp);
  const personal = pad('', 14);
  const persCd   = checkDigit(personal);

  const composite = passNo + passCd + dob + dobCd + exp + expCd + personal + persCd;
  const compCd = checkDigit(composite);

  const l2 = passNo + passCd + 'USA' + dob + dobCd + sex + exp + expCd + personal + persCd + compCd;
  return [l1, pad(l2, 44)];
}

/* ---------- render ---------- */
function render(d, viewOnly){
  $('fNo').textContent      = d.passport_number || '—';
  $('fSurname').textContent = d.lastname  || '—';
  $('fGiven').textContent   = d.firstname || '—';
  $('fNat').textContent     = d.nationality || 'United States of America';
  $('fDob').textContent     = d.dob || '—';
  $('fSex').textContent     = d.sex || '—';
  $('fPob').textContent     = d.birthplace || '—';
  $('fIssue').textContent   = d.issue_date  || '—';
  $('fExp').textContent     = d.expiry_date || '—';
  $('fAuth').textContent    = d.authority || 'United States Department of State';
  $('fSig').textContent     = ((d.firstname || '') + ' ' + (d.lastname || '')).trim() || '—';

  const img = $('fPhoto');
  img.src = d.photo || '';
  img.onerror = () => { img.style.display = 'none'; };
  img.style.display = '';

  const [m1, m2] = buildMRZ(d);
  $('mrz1').textContent = m1;
  $('mrz2').textContent = m2;

  $('ribbon').classList.toggle('hidden', !viewOnly);
}

/* ---------- open / close ---------- */
function openBook(){
  // start closed, then flip open on next frame for the animation
  book.setAttribute('data-open', 'false');
  stage.classList.remove('hidden');
  requestAnimationFrame(() => requestAnimationFrame(() =>
    book.setAttribute('data-open', 'true')));
}
function closeBook(){
  stage.classList.add('hidden');
  book.setAttribute('data-open', 'false');
  fetch(`https://${GetParentResourceName()}/close`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}'
  }).catch(() => {});
}

$('cover').addEventListener('click', () => book.setAttribute('data-open', 'true'));
$('closeBtn').addEventListener('click', closeBook);
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') closeBook();
});

/* ---------- NUI bridge ---------- */
window.addEventListener('message', (ev) => {
  const msg = ev.data || {};
  if (msg.action === 'open'){
    render(msg.data || {}, msg.viewOnly);
    openBook();
  } else if (msg.action === 'close'){
    closeBook();
  }
});

// FiveM provides GetParentResourceName; shim for browser preview.
if (typeof GetParentResourceName === 'undefined'){
  window.GetParentResourceName = () => 'state_department';
}
