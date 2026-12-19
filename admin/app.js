const API_BASE = window.location.origin + '/api/v1';

const I18N = {
  en: {
    appTitle: 'Egyptian Fantasy League',
    adminPortal: 'Admin Control Panel',
    loginDesc: 'Sign in with your EFL Admin account to manage Clubs, Players, Ratings, Photos, and Sponsorships synced live with the mobile app.',
    email: 'Email Address',
    password: 'Password',
    signIn: 'Sign In to Admin Panel',
    seasonTag: 'Season 2026/27',
    navOverview: 'Overview',
    navClubs: 'Clubs',
    navPlayers: 'Players',
    navSponsorships: 'Sponsorships',
    navSettings: 'Settings & Sync',
    logout: 'Log Out',
    connectedMobile: 'Synced with Mobile App',
    totalClubs: 'Total Clubs',
    totalPlayers: 'Total Players',
    totalSponsors: 'Active Sponsorships',
    totalManagers: 'Fantasy Managers',
    playersByPosition: 'Players by Position',
    quickActions: 'Quick Actions',
    addClub: 'Add Club',
    addPlayer: 'Add Player',
    addSponsor: 'Add Sponsorship',
    syncHint: 'Every club logo, player photo, position, rating, and sponsor you save here is stored in PostgreSQL and served directly to the Flutter mobile app.',
    searchClub: 'Search club...',
    searchPlayer: 'Search player name...',
    playerCol: 'Player',
    clubCol: 'Club',
    posCol: 'Position',
    ratingCol: 'Rating',
    priceCol: 'Price (EGP M)',
    statusCol: 'Status',
    ptsCol: 'Pts',
    actionsCol: 'Actions',
    sponsorsTitle: 'Sponsorships & Rewards',
  },
  ar: {
    appTitle: 'دوري الفانتازي المصري',
    adminPortal: 'لوحة تحكم الإدارة',
    loginDesc: 'سجّل الدخول بحساب الأدمن لإدارة الأندية واللاعبين والمراكز والتقييمات والصور والرعاة — مرتبطة مباشرة بتطبيق الموبايل.',
    email: 'البريد الإلكتروني',
    password: 'كلمة المرور',
    signIn: 'تسجيل الدخول للوحة التحكم',
    seasonTag: 'موسم ٢٠٢٦/٢٧',
    navOverview: 'نظرة عامة',
    navClubs: 'الأندية',
    navPlayers: 'اللاعبين',
    navSponsorships: 'الرعاة والجوائز',
    navSettings: 'الإعدادات والمزامنة',
    logout: 'تسجيل الخروج',
    connectedMobile: 'متصل بتطبيق الموبايل',
    totalClubs: 'إجمالي الأندية',
    totalPlayers: 'إجمالي اللاعبين',
    totalSponsors: 'الرعاة والمسابقات',
    totalManagers: 'المدربين المسجلين',
    playersByPosition: 'اللاعبين حسب المركز',
    quickActions: 'إجراءات سريعة',
    addClub: 'إضافة نادي',
    addPlayer: 'إضافة لاعب',
    addSponsor: 'إضافة راعي / مسابقة',
    syncHint: 'أي شعار نادي أو صورة لاعب أو مركز أو تقييم أو راعي تضيفه هنا يتم حفظه في قاعدة البيانات ويظهر مباشرة داخل تطبيق الموبايل.',
    searchClub: 'ابحث عن نادي...',
    searchPlayer: 'ابحث باسم اللاعب...',
    playerCol: 'اللاعب',
    clubCol: 'النادي',
    posCol: 'المركز',
    ratingCol: 'التقييم',
    priceCol: 'السعر (مليون ج.م)',
    statusCol: 'الحالة',
    ptsCol: 'النقاط',
    actionsCol: 'إجراءات',
    sponsorsTitle: 'الرعاة والجوائز',
  },
};

const state = {
  token: localStorage.getItem('efl_admin_token') || '',
  lang: localStorage.getItem('efl_admin_lang') || 'ar',
  dark: localStorage.getItem('efl_admin_dark') === 'true',
  user: null,
  clubs: [],
  players: [],
  sponsorships: [],
  section: 'overview',
};

function t(key) {
  return (I18N[state.lang] && I18N[state.lang][key]) || I18N.en[key] || key;
}

function resolveImg(url) {
  if (!url) return '';
  if (url.startsWith('http') || url.startsWith('data:')) return url;
  return window.location.origin + url;
}

function showToast(msg, type = 'success') {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.className = `toast ${type}`;
  setTimeout(() => el.classList.add('hidden'), 3200);
}

async function api(path, options = {}) {
  const headers = { 'Content-Type': 'application/json', ...(options.headers || {}) };
  if (state.token) headers.Authorization = `Bearer ${state.token}`;
  const res = await fetch(`${API_BASE}${path}`, { ...options, headers });
  const json = await res.json().catch(() => ({}));
  if (!res.ok || json.success === false) {
    const errMsg = json?.error?.message || `HTTP ${res.status}`;
    if (res.status === 401 && !path.includes('/auth/login')) {
      logout();
    }
    throw new Error(errMsg);
  }
  return json.data;
}

async function uploadImageFile(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = async () => {
      try {
        const res = await api('/admin/upload', {
          method: 'POST',
          body: JSON.stringify({ dataUrl: reader.result, filename: file.name }),
        });
        resolve(res.url);
      } catch (err) {
        reject(err);
      }
    };
    reader.onerror = () => reject(new Error('Failed to read file'));
    reader.readAsDataURL(file);
  });
}

function applyLocaleAndTheme() {
  document.documentElement.lang = state.lang;
  document.documentElement.dir = state.lang === 'ar' ? 'rtl' : 'ltr';
  document.body.classList.toggle('dark', state.dark);

  const langText = state.lang === 'ar' ? 'EN' : 'عربي';
  const themeText = state.dark ? '☀️' : '🌙';
  ['lang-toggle', 'login-lang-toggle'].forEach((id) => {
    const el = document.getElementById(id);
    if (el) el.textContent = langText;
  });
  ['theme-toggle', 'login-theme-toggle'].forEach((id) => {
    const el = document.getElementById(id);
    if (el) el.textContent = themeText;
  });

  document.querySelectorAll('[data-i18n]').forEach((el) => {
    el.textContent = t(el.dataset.i18n);
  });
  document.querySelectorAll('[data-i18n-placeholder]').forEach((el) => {
    el.placeholder = t(el.dataset.i18nPlaceholder);
  });
  updatePageTitle();
}

function updatePageTitle() {
  const map = {
    overview: 'navOverview',
    clubs: 'navClubs',
    players: 'navPlayers',
    sponsorships: 'navSponsorships',
    settings: 'navSettings',
  };
  const titleEl = document.getElementById('page-title');
  if (titleEl) titleEl.textContent = t(map[state.section] || 'navOverview');
}

function switchSection(section) {
  state.section = section;
  document.querySelectorAll('.nav-item').forEach((btn) => {
    btn.classList.toggle('active', btn.dataset.section === section);
  });
  document.querySelectorAll('.section').forEach((sec) => {
    sec.classList.toggle('active', sec.id === `sec-${section}`);
  });
  updatePageTitle();
  if (section === 'overview') loadOverview();
  if (section === 'clubs') loadClubs();
  if (section === 'players') loadPlayers();
  if (section === 'sponsorships') loadSponsorships();
  if (section === 'settings') loadSettings();
}

function showLogin() {
  document.getElementById('login-view').classList.remove('hidden');
  document.getElementById('app-view').classList.add('hidden');
}

function showApp() {
  document.getElementById('login-view').classList.add('hidden');
  document.getElementById('app-view').classList.remove('hidden');
  if (state.user) {
    const name = state.user.profile?.fullName || 'EFL Admin';
    document.getElementById('admin-name').textContent = name;
    document.getElementById('admin-email').textContent = state.user.email;
    document.getElementById('admin-initials').textContent = name
      .split(' ')
      .map((s) => s[0])
      .join('')
      .slice(0, 2)
      .toUpperCase();
  }
}

function logout() {
  state.token = '';
  state.user = null;
  localStorage.removeItem('efl_admin_token');
  showLogin();
}

// ============================================================
// OVERVIEW
// ============================================================
async function loadOverview() {
  try {
    const data = await api('/admin/overview');
    document.getElementById('kpi-clubs').textContent = data.clubsCount;
    document.getElementById('kpi-players').textContent = data.playersCount;
    document.getElementById('kpi-sponsors').textContent = data.sponsorsCount;
    document.getElementById('kpi-users').textContent = data.usersCount;

    const total = Math.max(1, data.playersCount);
    const colors = { GK: '#D6A63C', DEF: '#1565C0', MID: '#007B4F', FWD: '#C62828' };
    document.getElementById('pos-distribution').innerHTML = ['GK', 'DEF', 'MID', 'FWD']
      .map((pos) => {
        const count = data.byPosition?.[pos] || 0;
        const pct = Math.round((count / total) * 100);
        return `
          <div class="pos-bar-row">
            <span style="width:40px">${pos}</span>
            <div class="pos-bar-track">
              <div class="pos-bar-fill" style="width:${pct}%; background:${colors[pos]}"></div>
            </div>
            <span style="width:52px; text-align:end;">${count}</span>
          </div>
        `;
      })
      .join('');
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// ============================================================
// CLUBS
// ============================================================
async function loadClubs() {
  try {
    state.clubs = await api('/admin/clubs');
    renderClubs();
    populateClubFilter();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function populateClubFilter() {
  const select = document.getElementById('player-filter-club');
  const current = select.value;
  select.innerHTML =
    '<option value="">All Clubs</option>' +
    state.clubs.map((c) => `<option value="${c.id}">${c.name}</option>`).join('');
  select.value = current;
}

function renderClubs() {
  const q = (document.getElementById('club-search')?.value || '').toLowerCase();
  const list = state.clubs.filter(
    (c) =>
      c.name.toLowerCase().includes(q) ||
      (c.nameAr || '').toLowerCase().includes(q) ||
      c.shortCode.toLowerCase().includes(q)
  );
  const grid = document.getElementById('clubs-grid');
  if (!list.length) {
    grid.innerHTML = '<div class="card muted">No clubs found. Click "+ Add Club" to create one.</div>';
    return;
  }
  grid.innerHTML = list
    .map((c) => {
      const logo = c.logoUrl
        ? `<img src="${resolveImg(c.logoUrl)}" class="club-logo" alt="${c.name}" />`
        : `<div class="club-logo" style="background:${c.primaryColor}">${c.shortCode}</div>`;
      return `
        <div class="club-card">
          <div class="club-card-top">
            ${logo}
            <div>
              <h4>${c.name}</h4>
              <small>${c.nameAr || ''} · ${c.shortCode}</small>
            </div>
          </div>
          <div class="club-card-meta">
            <span>⚽ ${c._count?.players ?? 0} Players</span>
            <span>#${c.rank ?? '—'} · ${c.points ?? 0} pts</span>
          </div>
          <div class="card-actions">
            <button class="btn btn-soft btn-sm" style="flex:1" onclick="window.eflAdmin.openClubModal('${c.id}')">Edit</button>
            <button class="btn btn-danger btn-sm" onclick="window.eflAdmin.deleteClub('${c.id}')">Delete</button>
          </div>
        </div>
      `;
    })
    .join('');
}

function openClubModal(id = null) {
  const club = id ? state.clubs.find((c) => c.id === id) : null;
  openModal(club ? 'Edit Club' : t('addClub'), `
    <form id="club-form">
      <div class="field">
        <label>Club Logo (Upload Image or Paste URL)</label>
        <div class="image-upload-box">
          <img id="club-logo-preview" class="img-preview" src="${resolveImg(club?.logoUrl)}" alt="" />
          <div style="flex:1; display:flex; flex-direction:column; gap:6px;">
            <input type="file" id="club-logo-file" accept="image/*" />
            <input type="text" id="club-logo-url" placeholder="/uploads/... or https://..." value="${club?.logoUrl || ''}" />
          </div>
        </div>
      </div>
      <div class="form-row">
        <div class="field"><label>Club Name (EN) *</label><input id="club-name" required value="${club?.name || ''}" placeholder="Al Ahly" /></div>
        <div class="field"><label>Club Name (AR)</label><input id="club-name-ar" value="${club?.nameAr || ''}" placeholder="الأهلي" /></div>
      </div>
      <div class="form-row-3">
        <div class="field"><label>Code *</label><input id="club-code" required maxlength="5" value="${club?.shortCode || ''}" placeholder="AHL" /></div>
        <div class="field"><label>Color</label><input id="club-color" type="color" value="${club?.primaryColor || '#C62828'}" style="height:38px; padding:2px;" /></div>
        <div class="field"><label>API Team ID</label><input id="club-api-id" type="number" value="${club?.apiTeamId ?? ''}" placeholder="Optional" /></div>
      </div>
      <div class="form-row-3">
        <div class="field"><label>Stadium / Venue</label><input id="club-venue" value="${club?.venue || ''}" placeholder="Cairo Intl Stadium" /></div>
        <div class="field"><label>Rank</label><input id="club-rank" type="number" value="${club?.rank ?? ''}" /></div>
        <div class="field"><label>Points</label><input id="club-points" type="number" value="${club?.points ?? 0}" /></div>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:12px;">
        <button type="button" class="btn btn-soft" onclick="window.eflAdmin.closeModal()">Cancel</button>
        <button type="submit" class="btn btn-primary">Save Club</button>
      </div>
    </form>
  `);

  bindImageUpload('club-logo-file', 'club-logo-url', 'club-logo-preview');

  document.getElementById('club-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const apiIdVal = document.getElementById('club-api-id').value;
    const rankVal = document.getElementById('club-rank').value;
    const payload = {
      name: document.getElementById('club-name').value.trim(),
      nameAr: document.getElementById('club-name-ar').value.trim() || null,
      shortCode: document.getElementById('club-code').value.trim().toUpperCase(),
      primaryColor: document.getElementById('club-color').value,
      logoUrl: document.getElementById('club-logo-url').value.trim() || null,
      venue: document.getElementById('club-venue').value.trim() || null,
      apiTeamId: apiIdVal ? Number(apiIdVal) : null,
      rank: rankVal ? Number(rankVal) : null,
      points: Number(document.getElementById('club-points').value || 0),
    };
    try {
      if (club) {
        await api(`/admin/clubs/${club.id}`, { method: 'PUT', body: JSON.stringify(payload) });
        showToast('Club updated & synced to mobile app!');
      } else {
        await api('/admin/clubs', { method: 'POST', body: JSON.stringify(payload) });
        showToast('Club added & synced to mobile app!');
      }
      closeModal();
      loadClubs();
    } catch (err) {
      showToast(err.message, 'error');
    }
  });
}

async function deleteClub(id) {
  if (!confirm('Delete this club and all its players?')) return;
  try {
    await api(`/admin/clubs/${id}`, { method: 'DELETE' });
    showToast('Club deleted');
    loadClubs();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// ============================================================
// PLAYERS
// ============================================================
async function loadPlayers() {
  try {
    if (!state.clubs.length) state.clubs = await api('/admin/clubs');
    populateClubFilter();
    const params = new URLSearchParams();
    const q = document.getElementById('player-search')?.value.trim();
    const clubId = document.getElementById('player-filter-club')?.value;
    const pos = document.getElementById('player-filter-pos')?.value;
    if (q) params.set('search', q);
    if (clubId) params.set('clubId', clubId);
    if (pos) params.set('position', pos);
    state.players = await api(`/admin/players?${params.toString()}`);
    renderPlayers();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function renderPlayers() {
  const tbody = document.getElementById('players-tbody');
  if (!state.players.length) {
    tbody.innerHTML = '<tr><td colspan="8" class="muted" style="text-align:center; padding:24px;">No players found. Click "+ Add Player" to add players with photos & ratings.</td></tr>';
    return;
  }
  tbody.innerHTML = state.players
    .map((p) => {
      const rating = p.rating ?? 70;
      const ratingClass = rating >= 82 ? 'high' : rating < 68 ? 'low' : '';
      const photo = p.photoUrl
        ? `<img src="${resolveImg(p.photoUrl)}" class="player-photo" alt="${p.name}" />`
        : `<div class="player-photo">${p.shirtNumber ? '#' + p.shirtNumber : p.position}</div>`;
      return `
        <tr>
          <td>
            <div class="player-cell">
              ${photo}
              <div>
                <strong>${p.name}</strong>
                <div class="muted" style="font-size:11.5px; margin:0;">${p.nameAr || p.displayName || ''} ${p.shirtNumber ? `· #${p.shirtNumber}` : ''}</div>
              </div>
            </div>
          </td>
          <td>${p.club?.shortCode || '—'}</td>
          <td><span class="badge badge-${p.position.toLowerCase()}">${p.position}</span></td>
          <td><span class="rating-pill ${ratingClass}">${rating}</span></td>
          <td><strong>EGP ${Number(p.price).toFixed(1)}M</strong></td>
          <td>${p.status}</td>
          <td><strong>${p.totalPoints ?? 0}</strong></td>
          <td>
            <div class="card-actions">
              <button class="btn btn-soft btn-sm" onclick="window.eflAdmin.openPlayerModal('${p.id}')">Edit</button>
              <button class="btn btn-danger btn-sm" onclick="window.eflAdmin.deletePlayer('${p.id}')">Del</button>
            </div>
          </td>
        </tr>
      `;
    })
    .join('');
}

async function openPlayerModal(id = null) {
  if (!state.clubs.length) state.clubs = await api('/admin/clubs');
  if (!state.clubs.length) {
    showToast('Please add at least one Club first.', 'error');
    return;
  }
  const p = id ? state.players.find((x) => x.id === id) : null;
  const clubOptions = state.clubs
    .map((c) => `<option value="${c.id}" ${c.id === p?.clubId ? 'selected' : ''}>${c.name} (${c.shortCode})</option>`)
    .join('');

  openModal(p ? 'Edit Player' : t('addPlayer'), `
    <form id="player-form">
      <div class="field">
        <label>Player Photo (Upload Image or Paste URL)</label>
        <div class="image-upload-box">
          <img id="player-photo-preview" class="img-preview" src="${resolveImg(p?.photoUrl)}" alt="" />
          <div style="flex:1; display:flex; flex-direction:column; gap:6px;">
            <input type="file" id="player-photo-file" accept="image/*" />
            <input type="text" id="player-photo-url" placeholder="/uploads/... or https://..." value="${p?.photoUrl || ''}" />
          </div>
        </div>
      </div>
      <div class="form-row">
        <div class="field"><label>Full Name (EN) *</label><input id="pl-name" required value="${p?.name || ''}" placeholder="Emam Ashour" /></div>
        <div class="field"><label>Name (AR)</label><input id="pl-name-ar" value="${p?.nameAr || ''}" placeholder="إمام عاشور" /></div>
      </div>
      <div class="form-row-3">
        <div class="field"><label>Club *</label><select id="pl-club" required>${clubOptions}</select></div>
        <div class="field">
          <label>Position *</label>
          <select id="pl-pos" required>
            <option value="GK" ${p?.position === 'GK' ? 'selected' : ''}>GK (Goalkeeper)</option>
            <option value="DEF" ${p?.position === 'DEF' ? 'selected' : ''}>DEF (Defender)</option>
            <option value="MID" ${p?.position === 'MID' || !p ? 'selected' : ''}>MID (Midfielder)</option>
            <option value="FWD" ${p?.position === 'FWD' ? 'selected' : ''}>FWD (Forward)</option>
          </select>
        </div>
        <div class="field"><label>Shirt #</label><input id="pl-num" type="number" min="1" max="99" value="${p?.shirtNumber ?? ''}" /></div>
      </div>
      <div class="form-row-3">
        <div class="field"><label>Rating (1–100) *</label><input id="pl-rating" type="number" min="1" max="100" required value="${p?.rating ?? 75}" /></div>
        <div class="field"><label>Price / Rate (EGP M) *</label><input id="pl-price" type="number" step="0.1" min="3.5" max="20" required value="${p?.price ?? 6.5}" /></div>
        <div class="field">
          <label>Status</label>
          <select id="pl-status">
            <option value="FIT" ${p?.status === 'FIT' || !p ? 'selected' : ''}>FIT</option>
            <option value="DOUBTFUL" ${p?.status === 'DOUBTFUL' ? 'selected' : ''}>DOUBTFUL</option>
            <option value="INJURED" ${p?.status === 'INJURED' ? 'selected' : ''}>INJURED</option>
            <option value="SUSPENDED" ${p?.status === 'SUSPENDED' ? 'selected' : ''}>SUSPENDED</option>
          </select>
        </div>
      </div>
      <div class="form-row-3">
        <div class="field"><label>Total Points</label><input id="pl-pts" type="number" min="0" value="${p?.totalPoints ?? 0}" /></div>
        <div class="field"><label>Form</label><input id="pl-form" type="number" step="0.1" min="0" max="20" value="${p?.form ?? 0}" /></div>
        <div class="field"><label>Nationality</label><input id="pl-nat" value="${p?.nationality || 'Egypt'}" /></div>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:12px;">
        <button type="button" class="btn btn-soft" onclick="window.eflAdmin.closeModal()">Cancel</button>
        <button type="submit" class="btn btn-primary">Save Player</button>
      </div>
    </form>
  `);

  bindImageUpload('player-photo-file', 'player-photo-url', 'player-photo-preview');

  document.getElementById('player-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const numVal = document.getElementById('pl-num').value;
    const payload = {
      clubId: document.getElementById('pl-club').value,
      name: document.getElementById('pl-name').value.trim(),
      displayName: document.getElementById('pl-name').value.trim().split(' ').slice(-1)[0],
      nameAr: document.getElementById('pl-name-ar').value.trim() || null,
      position: document.getElementById('pl-pos').value,
      shirtNumber: numVal ? Number(numVal) : null,
      photoUrl: document.getElementById('player-photo-url').value.trim() || null,
      rating: Number(document.getElementById('pl-rating').value),
      price: Number(document.getElementById('pl-price').value),
      status: document.getElementById('pl-status').value,
      totalPoints: Number(document.getElementById('pl-pts').value || 0),
      form: Number(document.getElementById('pl-form').value || 0),
      nationality: document.getElementById('pl-nat').value.trim() || null,
    };
    try {
      if (p) {
        await api(`/admin/players/${p.id}`, { method: 'PUT', body: JSON.stringify(payload) });
        showToast('Player updated & synced to mobile app!');
      } else {
        await api('/admin/players', { method: 'POST', body: JSON.stringify(payload) });
        showToast('Player added & synced to mobile app!');
      }
      closeModal();
      loadPlayers();
    } catch (err) {
      showToast(err.message, 'error');
    }
  });
}

async function deletePlayer(id) {
  if (!confirm('Delete this player?')) return;
  try {
    await api(`/admin/players/${id}`, { method: 'DELETE' });
    showToast('Player deleted');
    loadPlayers();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// ============================================================
// SPONSORSHIPS & REWARDS
// ============================================================
async function loadSponsorships() {
  try {
    state.sponsorships = await api('/admin/sponsorships');
    renderSponsorships();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function renderSponsorships() {
  const grid = document.getElementById('sponsors-grid');
  if (!state.sponsorships.length) {
    grid.innerHTML = '<div class="card muted">No sponsorships yet. Click "+ Add Sponsorship".</div>';
    return;
  }
  grid.innerHTML = state.sponsorships
    .map((s) => {
      const banner = s.bannerUrl ? `<img src="${resolveImg(s.bannerUrl)}" class="sponsor-banner" alt="" />` : '';
      const logo = s.sponsorLogoUrl ? `<img src="${resolveImg(s.sponsorLogoUrl)}" class="sponsor-logo-sm" alt="" />` : '';
      return `
        <div class="sponsor-card">
          ${banner}
          <div class="sponsor-body">
            <div class="sponsor-top">
              <div style="display:flex; align-items:center; gap:8px;">
                ${logo}
                <span class="tier-tag">${s.tier || 'GOLD'} · ${s.sponsor}</span>
              </div>
              <small style="color:var(--gold); font-weight:700;">${s.gwRange}</small>
            </div>
            <h4>${s.title}</h4>
            <p>${s.description}</p>
            <div class="card-actions" style="margin-top:auto; padding-top:10px;">
              <button class="btn btn-gold btn-sm" style="flex:1" onclick="window.eflAdmin.openSponsorModal('${s.id}')">Edit</button>
              <button class="btn btn-outline-light btn-sm" onclick="window.eflAdmin.deleteSponsor('${s.id}')">Delete</button>
            </div>
          </div>
        </div>
      `;
    })
    .join('');
}

function openSponsorModal(id = null) {
  const s = id ? state.sponsorships.find((x) => x.id === id) : null;
  const deadlineVal = s?.deadline ? new Date(s.deadline).toISOString().slice(0, 10) : '2027-02-20';
  const prizes = Array.isArray(s?.prizesJson) && s.prizesJson.length
    ? s.prizesJson
    : [{ place: '1st Place', prize: 'VIP Tickets + Smartphone' }];

  openModal(s ? 'Edit Sponsorship' : t('addSponsor'), `
    <form id="sponsor-form">
      <div class="form-row">
        <div class="field"><label>Sponsor Name *</label><input id="sp-sponsor" required value="${s?.sponsor || ''}" placeholder="NileTel" /></div>
        <div class="field">
          <label>Tier</label>
          <select id="sp-tier">
            <option value="TITLE" ${s?.tier === 'TITLE' ? 'selected' : ''}>TITLE</option>
            <option value="GOLD" ${s?.tier === 'GOLD' || !s ? 'selected' : ''}>GOLD</option>
            <option value="SILVER" ${s?.tier === 'SILVER' ? 'selected' : ''}>SILVER</option>
            <option value="OFFICIAL" ${s?.tier === 'OFFICIAL' ? 'selected' : ''}>OFFICIAL</option>
          </select>
        </div>
      </div>
      <div class="field">
        <label>Sponsor Logo (Upload or URL)</label>
        <div class="image-upload-box">
          <img id="sp-logo-preview" class="img-preview" src="${resolveImg(s?.sponsorLogoUrl)}" alt="" />
          <div style="flex:1; display:flex; flex-direction:column; gap:6px;">
            <input type="file" id="sp-logo-file" accept="image/*" />
            <input type="text" id="sp-logo-url" placeholder="/uploads/... or https://..." value="${s?.sponsorLogoUrl || ''}" />
          </div>
        </div>
      </div>
      <div class="field">
        <label>Banner Image (Upload or URL)</label>
        <div class="image-upload-box">
          <img id="sp-banner-preview" class="img-preview" src="${resolveImg(s?.bannerUrl)}" alt="" />
          <div style="flex:1; display:flex; flex-direction:column; gap:6px;">
            <input type="file" id="sp-banner-file" accept="image/*" />
            <input type="text" id="sp-banner-url" placeholder="/uploads/... or https://..." value="${s?.bannerUrl || ''}" />
          </div>
        </div>
      </div>
      <div class="form-row">
        <div class="field"><label>Competition Title (EN) *</label><input id="sp-title" required value="${s?.title || ''}" placeholder="NileTel Golden Cup" /></div>
        <div class="field"><label>Title (AR)</label><input id="sp-title-ar" value="${s?.titleAr || ''}" placeholder="كأس نايل تيل الذهبي" /></div>
      </div>
      <div class="field"><label>Description *</label><textarea id="sp-desc" rows="2" required>${s?.description || ''}</textarea></div>
      <div class="form-row-3">
        <div class="field"><label>GW Range</label><input id="sp-gw" value="${s?.gwRange || 'GW 18–22'}" /></div>
        <div class="field"><label>Deadline</label><input id="sp-deadline" type="date" required value="${deadlineVal}" /></div>
        <div class="field">
          <label>Status</label>
          <select id="sp-status">
            <option value="ACTIVE" ${s?.status === 'ACTIVE' || !s ? 'selected' : ''}>ACTIVE</option>
            <option value="UPCOMING" ${s?.status === 'UPCOMING' ? 'selected' : ''}>UPCOMING</option>
            <option value="COMPLETED" ${s?.status === 'COMPLETED' ? 'selected' : ''}>COMPLETED</option>
          </select>
        </div>
      </div>
      <div class="field">
        <label>Prizes Breakdown</label>
        <div id="prizes-container">
          ${prizes.map((p) => `
            <div class="prize-row">
              <input class="pz-place" placeholder="1st Place" value="${p.place}" />
              <input class="pz-prize" placeholder="VIP Tickets" value="${p.prize}" />
            </div>
          `).join('')}
        </div>
        <button type="button" class="btn btn-soft btn-sm" id="add-prize-row">+ Add Prize Row</button>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:12px;">
        <button type="button" class="btn btn-soft" onclick="window.eflAdmin.closeModal()">Cancel</button>
        <button type="submit" class="btn btn-primary">Save Sponsorship</button>
      </div>
    </form>
  `);

  bindImageUpload('sp-logo-file', 'sp-logo-url', 'sp-logo-preview');
  bindImageUpload('sp-banner-file', 'sp-banner-url', 'sp-banner-preview');

  document.getElementById('add-prize-row').addEventListener('click', () => {
    const c = document.getElementById('prizes-container');
    const row = document.createElement('div');
    row.className = 'prize-row';
    row.innerHTML = '<input class="pz-place" placeholder="Place" /><input class="pz-prize" placeholder="Prize" />';
    c.appendChild(row);
  });

  document.getElementById('sponsor-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const prizesJson = [...document.querySelectorAll('#prizes-container .prize-row')]
      .map((r) => ({
        place: r.querySelector('.pz-place').value.trim(),
        prize: r.querySelector('.pz-prize').value.trim(),
      }))
      .filter((x) => x.place && x.prize);

    const payload = {
      sponsor: document.getElementById('sp-sponsor').value.trim(),
      tier: document.getElementById('sp-tier').value,
      sponsorLogoUrl: document.getElementById('sp-logo-url').value.trim() || null,
      bannerUrl: document.getElementById('sp-banner-url').value.trim() || null,
      title: document.getElementById('sp-title').value.trim(),
      titleAr: document.getElementById('sp-title-ar').value.trim() || null,
      description: document.getElementById('sp-desc').value.trim(),
      gwRange: document.getElementById('sp-gw').value.trim(),
      deadline: document.getElementById('sp-deadline').value,
      status: document.getElementById('sp-status').value,
      prizesJson,
    };

    try {
      if (s) {
        await api(`/admin/sponsorships/${s.id}`, { method: 'PUT', body: JSON.stringify(payload) });
        showToast('Sponsorship updated!');
      } else {
        await api('/admin/sponsorships', { method: 'POST', body: JSON.stringify(payload) });
        showToast('Sponsorship added!');
      }
      closeModal();
      loadSponsorships();
    } catch (err) {
      showToast(err.message, 'error');
    }
  });
}

async function deleteSponsor(id) {
  if (!confirm('Delete this sponsorship?')) return;
  try {
    await api(`/admin/sponsorships/${id}`, { method: 'DELETE' });
    showToast('Sponsorship deleted');
    loadSponsorships();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// ============================================================
// SETTINGS & SYNC
// ============================================================
async function loadSettings() {
  document.getElementById('mobile-api-info').textContent =
`API Base URL (Web/Desktop): ${API_BASE}
API Base URL (Android Emulator): http://10.0.2.2:4000/api/v1
Media Host (Uploaded Images): ${window.location.origin}/uploads/<file>`;

  try {
    const status = await api('/football/sync/status');
    document.getElementById('sync-status-text').textContent =
      `Source: ${status.source} | League ID: ${status.leagueId} | Season: ${status.season} | API Key Configured: ${status.apiConfigured ? 'YES' : 'NO'}`;
  } catch (err) {
    document.getElementById('sync-status-text').textContent = err.message;
  }
}

// ============================================================
// MODAL & IMAGE UPLOAD HELPERS
// ============================================================
function openModal(title, html) {
  document.getElementById('modal-title').textContent = title;
  document.getElementById('modal-body').innerHTML = html;
  document.getElementById('modal-overlay').classList.remove('hidden');
}

function closeModal() {
  document.getElementById('modal-overlay').classList.add('hidden');
}

function bindImageUpload(fileInputId, urlInputId, previewId) {
  const fileEl = document.getElementById(fileInputId);
  const urlEl = document.getElementById(urlInputId);
  const previewEl = document.getElementById(previewId);

  urlEl.addEventListener('input', () => {
    previewEl.src = resolveImg(urlEl.value.trim());
  });

  fileEl.addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      showToast('Uploading image...');
      const uploadedUrl = await uploadImageFile(file);
      urlEl.value = uploadedUrl;
      previewEl.src = resolveImg(uploadedUrl);
      showToast('Image uploaded!');
    } catch (err) {
      showToast(err.message, 'error');
    }
  });
}

// ============================================================
// INIT & EVENTS
// ============================================================
window.eflAdmin = { openClubModal, deleteClub, openPlayerModal, deletePlayer, openSponsorModal, deleteSponsor, closeModal };

document.addEventListener('DOMContentLoaded', async () => {
  applyLocaleAndTheme();

  ['lang-toggle', 'login-lang-toggle'].forEach((id) => {
    document.getElementById(id).addEventListener('click', () => {
      state.lang = state.lang === 'ar' ? 'en' : 'ar';
      localStorage.setItem('efl_admin_lang', state.lang);
      applyLocaleAndTheme();
    });
  });

  ['theme-toggle', 'login-theme-toggle'].forEach((id) => {
    document.getElementById(id).addEventListener('click', () => {
      state.dark = !state.dark;
      localStorage.setItem('efl_admin_dark', String(state.dark));
      applyLocaleAndTheme();
    });
  });

  document.getElementById('modal-close').addEventListener('click', closeModal);
  document.getElementById('modal-overlay').addEventListener('click', (e) => {
    if (e.target.id === 'modal-overlay') closeModal();
  });

  document.getElementById('logout-btn').addEventListener('click', logout);
  document.querySelectorAll('.nav-item').forEach((btn) => {
    btn.addEventListener('click', () => switchSection(btn.dataset.section));
  });

  document.getElementById('btn-add-club').addEventListener('click', () => openClubModal());
  document.getElementById('btn-add-player').addEventListener('click', () => openPlayerModal());
  document.getElementById('btn-add-sponsor').addEventListener('click', () => openSponsorModal());

  document.getElementById('club-search').addEventListener('input', renderClubs);
  document.getElementById('player-search').addEventListener('input', () => loadPlayers());
  document.getElementById('player-filter-club').addEventListener('change', () => loadPlayers());
  document.getElementById('player-filter-pos').addEventListener('change', () => loadPlayers());

  document.getElementById('btn-trigger-sync').addEventListener('click', async () => {
    const out = document.getElementById('sync-output');
    out.classList.remove('hidden');
    out.textContent = 'Syncing with Football Data Provider...';
    try {
      const res = await api('/football/sync/trigger', { method: 'POST' });
      out.textContent = JSON.stringify(res, null, 2);
      showToast('Sync completed!');
    } catch (err) {
      out.textContent = err.message;
      showToast(err.message, 'error');
    }
  });

  document.getElementById('login-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const errEl = document.getElementById('login-error');
    errEl.classList.add('hidden');
    const email = document.getElementById('login-email').value.trim();
    const password = document.getElementById('login-password').value;
    try {
      const res = await api('/auth/login', {
        method: 'POST',
        body: JSON.stringify({ email, password }),
      });
      state.token = res.token;
      localStorage.setItem('efl_admin_token', res.token);
      const me = await api('/auth/me');
      if (me.role !== 'ADMIN') {
        logout();
        throw new Error('This account does not have ADMIN privileges.');
      }
      state.user = me;
      showApp();
      switchSection('overview');
    } catch (err) {
      errEl.textContent = err.message;
      errEl.classList.remove('hidden');
    }
  });

  // Restore session if token exists
  if (state.token) {
    try {
      const me = await api('/auth/me');
      if (me.role === 'ADMIN') {
        state.user = me;
        showApp();
        switchSection('overview');
        return;
      }
    } catch (_) {
      logout();
    }
  }
  showLogin();
});
