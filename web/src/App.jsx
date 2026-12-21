import { useCallback, useEffect, useMemo, useState } from "react";
import "./styles.css";

const API_BASE = (import.meta.env.VITE_API_URL || "https://efl-production-1a0caa59.up.railway.app").replace(/\/$/, "");
const NAV = [
  ["overview", "▦", "Overview"],
  ["fantasy", "♛", "Fantasy Rankings"],
  ["matches", "◷", "Match Center"],
  ["arena", "⚔", "Arena Rankings"],
  ["ranks", "✦", "Ranks & XP"],
];
const TITLES = Object.fromEntries(NAV.map(([id, , label]) => [id, label]));
const RANKS = [
  ["Rookie", 0], ["Contender", 250], ["Rising Star", 700],
  ["Playmaker", 1500], ["Tactician", 2800], ["Elite", 4500],
  ["Master", 7000], ["Legend", 10500], ["EFL Unreal", 15000],
];
const STATUS_LABELS = {
  NS: "UPCOMING", TBD: "TBD", LIVE: "LIVE", "1H": "FIRST HALF",
  HT: "HALF TIME", "2H": "SECOND HALF", ET: "EXTRA TIME",
  BT: "BREAK", P: "PENALTIES", FT: "FULL TIME", AET: "AFTER EXTRA TIME",
  PEN: "PENALTIES", PST: "POSTPONED", CANC: "CANCELLED",
  SUSP: "SUSPENDED", INT: "INTERRUPTED", ABD: "ABANDONED",
};
const asArray = (value) => Array.isArray(value) ? value : [];
const asObject = (value) => value && typeof value === "object" ? value : {};

async function getJson(path, signal) {
  const response = await fetch(`${API_BASE}/api/v1/public/${path}`, {
    signal,
    headers: { Accept: "application/json" },
  });
  const body = await response.json().catch(() => null);
  if (!response.ok || body?.success !== true) {
    throw new Error(body?.error?.message || `Request failed (${response.status})`);
  }
  return body.data;
}

function usePublicData(view) {
  const [state, setState] = useState({ data: null, loading: true, error: "" });
  const [requestKey, setRequestKey] = useState(0);
  const path = view === "fantasy" ? "fantasy"
    : view === "matches" ? "fixtures?limit=100"
    : view === "arena" ? "arena"
    : view === "overview" ? "clubs" : "gameweeks";

  const load = useCallback(async (signal) => {
    setState((old) => ({ ...old, loading: true, error: "" }));
    try {
      const data = await getJson(path, signal);
      if (!signal.aborted) setState({ data, loading: false, error: "" });
    } catch (error) {
      if (!signal.aborted) setState({ data: null, loading: false, error: error.message || "Unable to load data." });
    }
  }, [path]);

  useEffect(() => {
    const controller = new AbortController();
    load(controller.signal);
    return () => controller.abort();
  }, [load, requestKey]);

  const retry = useCallback(() => setRequestKey((key) => key + 1), []);

  return { ...state, retry };
}

function useRoute() {
  const readRoute = () => {
    const candidate = window.location.hash.replace(/^#\/?/, "").split("/")[0];
    return TITLES[candidate] ? candidate : "overview";
  };
  const [view, setView] = useState(readRoute);
  useEffect(() => {
    const onChange = () => setView(readRoute());
    window.addEventListener("hashchange", onChange);
    window.addEventListener("popstate", onChange);
    if (!window.location.hash) window.history.replaceState(null, "", "#/overview");
    return () => {
      window.removeEventListener("hashchange", onChange);
      window.removeEventListener("popstate", onChange);
    };
  }, []);
  const navigate = useCallback((next) => {
    if (!TITLES[next]) return;
    if (window.location.hash !== `#/${next}`) window.location.hash = `/${next}`;
    setView(next);
  }, []);
  return { view, navigate };
}

function App() {
  const { view, navigate } = useRoute();
  const [menuOpen, setMenuOpen] = useState(false);
  const go = (next) => { navigate(next); setMenuOpen(false); };
  return (
    <div className="app-shell">
      <aside className={`sidebar ${menuOpen ? "open" : ""}`}>
        <a className="brand" href="#/overview" onClick={() => setMenuOpen(false)}>
          <span className="brand-mark">E</span>
          <span><b>EFL</b><small>EGYPTIAN FANTASY LEAGUE</small></span>
        </a>
        <div className="side-label">COMPETE</div>
        <nav aria-label="Main navigation">
          {NAV.map(([id, icon, label]) => (
            <a key={id} href={`#/${id}`} className={`nav-link ${view === id ? "active" : ""}`}
              aria-current={view === id ? "page" : undefined} onClick={() => setMenuOpen(false)}>
              <span aria-hidden="true">{icon}</span>{label}
            </a>
          ))}
        </nav>
        <div className="sidebar-bottom">
          <div className="season-chip"><span className="live-dot" /><span><b>EGYPTIAN PREMIER LEAGUE</b><small>SEASON 2026</small></span></div>
          <p>إحنا الدوري.. إحنا الحكاية!</p>
        </div>
      </aside>
      {menuOpen && <button className="sidebar-scrim" aria-label="Close navigation" onClick={() => setMenuOpen(false)} />}
      <main className="main">
        <header className="topbar">
          <button className="mobile-menu" onClick={() => setMenuOpen(!menuOpen)} aria-label="Toggle menu" aria-expanded={menuOpen}>☰</button>
          <div><span className="eyebrow">THE HOME OF EGYPTIAN FANTASY</span><h1>{TITLES[view]}</h1></div>
          <div className="top-actions"><span className="season-pill">2026 SEASON</span><span className="avatar" aria-label="EFL">E</span></div>
        </header>
        <LiveSection view={view} navigate={go} />
        <footer><b>EFL</b><span>POWERED BY MATRIX DATA EGYPT</span><span>إحنا الدوري.. إحنا الحكاية! 🏆</span></footer>
      </main>
    </div>
  );
}

function LiveSection({ view, navigate }) {
  const { data, loading, error, retry } = usePublicData(view);
  if (loading) return <section className="module-panel"><span className="eyebrow red">EFL LIVE DATA</span><h2>{TITLES[view]}</h2><Loading /></section>;
  if (error) return <section className="module-panel"><span className="eyebrow red">CONNECTION ISSUE</span><h2>We couldn't load the data</h2><p>{error}</p><button className="primary-btn" onClick={retry}>Try again ↻</button><p className="muted">Check the API URL and public endpoint availability.</p></section>;
  if (view === "overview") return <Overview clubs={asArray(data)} navigate={navigate} />;
  if (view === "fantasy") return <Fantasy data={asObject(data)} />;
  if (view === "matches") return <Matches data={asObject(data)} />;
  if (view === "arena") return <Arena data={asObject(data)} />;
  return <Ranks />;
}

function Overview({ clubs, navigate }) {
  const clubCount = clubs.length;
  return <>
    <section className="hero">
      <div className="hero-copy"><span className="eyebrow red">YOUR GAME. YOUR GLORY.</span><h2>THE RACE<br /><em>NEVER STOPS.</em></h2>
        <p>Track the rankings. Follow every match. Own your place in the Arena.</p>
        <div className="hero-actions"><button className="primary-btn" onClick={() => navigate("fantasy")}>Explore Rankings <b>↗</b></button><button className="ghost-btn" onClick={() => navigate("matches")}>Match Center</button></div>
      </div>
      <div className="hero-art" aria-hidden="true"><div className="orbit orbit-one" /><div className="orbit orbit-two" /><div className="hero-ball">⚽</div><div className="hero-stamp">EFL<span>2026</span></div></div>
      <div className="hero-index">01 <span>/ 03</span></div>
    </section>
    <div className="preview-note"><span>●</span> CONNECTED TO EFL PUBLIC API</div>
    <section className="section-head"><div><span className="eyebrow">THE BIG PICTURE</span><h2>Competition at a glance</h2></div><span className="muted">EFL UNIVERSE</span></section>
    <section className="stats-grid">
      <StatCard icon="♛" tone="red-icon" label="FANTASY RANKINGS" value="01" detail="Overall & gameweek standings" onClick={() => navigate("fantasy")} action="Open leaderboard" />
      <StatCard icon="⚽" tone="gold-icon" label="EGYPTIAN CLUBS" value={clubCount} detail="Clubs in the current league table" onClick={() => navigate("matches")} action="Match Center" />
      <StatCard icon="⚔" tone="blue-icon" label="ARENA RANKINGS" value="03" detail="Head-to-Head & XP leaderboard" onClick={() => navigate("arena")} action="Open Arena" />
    </section>
    <section className="content-grid">
      <article className="panel"><div className="panel-head"><div><span className="eyebrow">EGYPTIAN PREMIER LEAGUE</span><h3>Club standings</h3></div><button className="text-btn" onClick={() => navigate("matches")}>Full table ↗</button></div><ClubTable rows={clubs.slice(0, 5)} /></article>
      <article className="panel arena-panel"><div className="panel-head"><div><span className="eyebrow red">ARENA</span><h3>Climb the ranks</h3></div><span className="arena-symbol">✦</span></div>
        <div className="rank-track"><span>ROOKIE</span><b>→</b><span>ELITE</span><b>→</b><span>EFL UNREAL</span></div>
        <p className="muted">Earn XP through Head-to-Head competition and rise through nine Arena ranks.</p><button className="outline-btn" onClick={() => navigate("arena")}>Explore Arena ↗</button>
      </article>
    </section>
  </>;
}

function StatCard({ icon, tone, label, value, detail, onClick, action }) {
  return <article className="stat-card"><div className={`stat-icon ${tone}`}>{icon}</div><span>{label}</span><strong>{value}</strong><small>{detail}</small><button className="card-link" onClick={onClick}>{action} ↗</button></article>;
}
function PageIntro({ eyebrow, title, description, children }) {
  return <section className="module-panel"><span className="eyebrow red">{eyebrow}</span><h2>{title}</h2><p>{description}</p>{children}</section>;
}
function Empty({ label }) {
  return <div className="empty-state"><span>✦</span><b>{label || "No data available yet"}</b><small>There is no published information to show right now.</small></div>;
}
function Fantasy({ data }) {
  const [gw, setGw] = useState("overall");
  const [rows, setRows] = useState(asArray(data.items));
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [availableGameweeks, setAvailableGameweeks] = useState([]);
  useEffect(() => {
    const controller = new AbortController();
    getJson("gameweeks", controller.signal).then((items) => {
      if (!controller.signal.aborted) {
        setAvailableGameweeks(asArray(items).map((item) => Number(item.number)).filter((number) => Number.isInteger(number) && number > 0));
      }
    }).catch(() => {
      if (!controller.signal.aborted) setAvailableGameweeks([]);
    });
    return () => controller.abort();
  }, []);
  useEffect(() => setRows(asArray(data.items)), [data.items]);

  async function changeGw(value) {
    setGw(value); setBusy(true); setMessage("");
    try {
      const result = await getJson(value === "overall" ? "fantasy" : `fantasy?gameweek=${encodeURIComponent(value)}`);
      setRows(asArray(result?.items));
    } catch (error) { setMessage(error.message || "Unable to load this gameweek."); }
    finally { setBusy(false); }
  }
  return <PageIntro eyebrow="FANTASY LEADERBOARD" title="The managers' table" description="Fantasy standings are ranked by total fantasy points. Select a gameweek to see its separate leaderboard.">
    <div className="toolbar"><label htmlFor="gwSelect">Leaderboard</label><select id="gwSelect" value={gw} onChange={(e) => changeGw(e.target.value)}><option value="overall">Overall</option>{availableGameweeks.map((n) => <option key={n} value={n}>Gameweek {n}</option>)}</select></div>
    {message && <p className="inline-error" role="alert">{message}</p>}
    {busy ? <Loading /> : rows.length ? <FantasyTable rows={rows} /> : <Empty label="No public fantasy teams yet" />}
  </PageIntro>;
}
function FantasyTable({ rows }) {
  return <div className="table-wrap"><table><thead><tr><th>RANK</th><th>MANAGER / TEAM</th><th>FAVORITE CLUB</th><th>POINTS</th></tr></thead><tbody>
    {rows.map((r, i) => <tr key={r.username || r.teamId || r.teamName || i}><td><b className={`rank ${i === 0 ? "first" : ""}`}>{String(r.rank || i + 1).padStart(2, "0")}</b></td>
      <td><span className="manager"><Avatar src={r.avatarUrl} name={r.manager} /><span><b>{r.manager || "EFL Manager"}</b><small>{r.teamName || "Fantasy Team"}</small></span></span></td>
      <td>{r.favoriteClub?.name || "—"}</td><td className="points">{Number(r.points || 0).toLocaleString()}</td></tr>)}
  </tbody></table></div>;
}
function ClubTable({ rows }) {
  if (!rows.length) return <Empty label="League standings are not available" />;
  return <div className="table-wrap"><table><thead><tr><th>POS</th><th>CLUB</th><th>P</th><th>GD</th><th>PTS</th></tr></thead><tbody>
    {rows.map((r, i) => <tr key={r.id || r.name || i}><td><b className={`rank ${i === 0 ? "first" : ""}`}>{r.rank || i + 1}</b></td>
      <td><span className="manager"><Avatar src={r.logoUrl} name={r.shortCode || r.name} /><b>{r.name}</b></span></td><td>{r.played ?? "—"}</td>
      <td>{Number.isFinite(Number(r.goalsFor)) && Number.isFinite(Number(r.goalsAgainst)) ? Number(r.goalsFor) - Number(r.goalsAgainst) : "—"}</td><td className="points">{r.points ?? "—"}</td></tr>)}
  </tbody></table></div>;
}
function Matches({ data }) {
  const [tab, setTab] = useState("fixtures");
  const [status, setStatus] = useState("all");
  const [team, setTeam] = useState("all");
  const fixtures = asArray(data.items);
  const teams = useMemo(() => [...new Set(fixtures.flatMap((f) => [f.homeClub?.name, f.awayClub?.name]).filter(Boolean))].sort(), [fixtures]);
  const filtered = fixtures.filter((f) => (status === "all" || f.status === status)
    && (team === "all" || f.homeClub?.name === team || f.awayClub?.name === team));
  return <PageIntro eyebrow="EGYPTIAN PREMIER LEAGUE" title="Match Center" description="Follow fixtures, results and official club standings.">
    <div className="segmented" role="tablist" aria-label="Match Center sections">
      <button role="tab" aria-selected={tab === "fixtures"} className={tab === "fixtures" ? "selected" : ""} onClick={() => setTab("fixtures")}>Fixtures & results</button>
      <button role="tab" aria-selected={tab === "table"} className={tab === "table" ? "selected" : ""} onClick={() => setTab("table")}>Club standings</button>
    </div>
    {tab === "table" ? <ClubStandings /> : <>
      <div className="filter-toolbar"><label>Status <select value={status} onChange={(e) => setStatus(e.target.value)}><option value="all">All matches</option>{[...new Set(fixtures.map((f) => f.status).filter(Boolean))].sort().map((s) => <option key={s} value={s}>{STATUS_LABELS[s] || s}</option>)}</select></label>
        <label>Club <select value={team} onChange={(e) => setTeam(e.target.value)}><option value="all">All clubs</option>{teams.map((name) => <option key={name} value={name}>{name}</option>)}</select></label>
        <span className="muted">{filtered.length} matches</span>
      </div>
      {filtered.length ? <div className="fixture-list">{filtered.map((f) => <Fixture key={f.id} item={f} />)}</div> : <Empty label="No matches match these filters" />}
    </>}
  </PageIntro>;
}
function ClubStandings() {
  const [clubs, setClubs] = useState([]);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  useEffect(() => {
    const controller = new AbortController();
    getJson("clubs", controller.signal).then((data) => setClubs(asArray(data))).catch((e) => {
      if (e.name !== "AbortError") setError(e.message);
    }).finally(() => { if (!controller.signal.aborted) setLoading(false); });
    return () => controller.abort();
  }, []);
  if (loading) return <Loading />;
  if (error) return <p className="inline-error" role="alert">{error}</p>;
  return <ClubTable rows={clubs} />;
}
function Fixture({ item }) {
  const status = STATUS_LABELS[item.status] || item.status || "SCHEDULED";
  const kickoff = item.kickoff ? new Date(item.kickoff) : null;
  const dateLabel = kickoff && !Number.isNaN(kickoff.getTime())
    ? kickoff.toLocaleString(undefined, { dateStyle: "medium", timeStyle: "short" }) : "Date TBC";
  return <article className="fixture-card"><div className="fixture-meta"><span>GW {item.gameweek?.number ?? "—"}</span><span className={item.status === "LIVE" ? "live-label" : ""}>{status}{item.minute ? ` · ${item.minute}'` : ""}</span><time>{dateLabel}</time></div>
    <div className="fixture-teams"><span>{item.homeClub?.name || "Home"}</span><b>{item.homeScore ?? "—"} : {item.awayScore ?? "—"}</b><span>{item.awayClub?.name || "Away"}</span></div>
    {item.venue && <small className="muted">{item.venue}</small>}</article>;
}
function Arena({ data }) {
  const rows = asArray(data.items);
  return <PageIntro eyebrow="THE ARENA" title="XP leaderboard" description="Arena ranking is based on XP earned in Head-to-Head competition, separate from Fantasy Points and club standings.">
    {rows.length ? <div className="table-wrap"><table><thead><tr><th>RANK</th><th>PLAYER</th><th>ARENA RANK</th><th>SEASON XP</th><th>W-D-L</th></tr></thead><tbody>
      {rows.map((r, i) => <tr key={r.username || r.userId || i}><td><b className={`rank ${i === 0 ? "first" : ""}`}>{String(r.rank || i + 1).padStart(2, "0")}</b></td>
        <td><span className="manager"><Avatar src={r.avatarUrl} name={r.manager} /><b>{r.manager || "EFL Player"}</b></span></td><td><span className="rank-pill">{r.rankInfo?.name || "Rookie"}</span></td>
        <td className="points">{Number(r.xp || 0).toLocaleString()}</td><td>{r.wins ?? 0}-{r.draws ?? 0}-{r.losses ?? 0}</td></tr>)}
    </tbody></table></div> : <Empty label="No Arena XP rankings yet" />}
  </PageIntro>;
}
function Ranks() {
  return <PageIntro eyebrow="ARENA PROGRESSION" title="Nine ranks. One journey." description="Arena XP progression thresholds currently displayed by the EFL web dashboard. Confirm these values against the production XP rules before treating them as authoritative.">
    <div className="rank-grid">{RANKS.map(([name, xp], i) => <article className="rank-card" key={name}><span>{String(i + 1).padStart(2, "0")}</span><b>{name}</b><small>{xp.toLocaleString()} XP</small></article>)}</div>
  </PageIntro>;
}
function Avatar({ src, name }) {
  const [failed, setFailed] = useState(false);
  useEffect(() => setFailed(false), [src]);
  return src && !failed
    ? <img className="mini-avatar" src={src} alt="" loading="lazy" referrerPolicy="no-referrer" onError={() => setFailed(true)} />
    : <i className="mini-avatar fallback-avatar" aria-hidden="true">{(name || "E").slice(0, 2).toUpperCase()}</i>;
}
function Loading() { return <div className="loading-state" role="status"><span className="spinner" /><p>Loading official EFL data…</p></div>; }

export default App;
