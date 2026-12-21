import { useState } from "react";
import "./styles.css";

const sections = [
  ["overview","▦","Overview"],["fantasy","♛","Fantasy Rankings"],
  ["matches","◷","Match Center"],["arena","⚔","Arena Rankings"],["ranks","✦","Ranks & XP"]
];
const titles = Object.fromEntries(sections.map(([id,,label])=>[id,label]));

function App(){
  const [view,setView]=useState("overview");
  const [menuOpen,setMenuOpen]=useState(false);
  const navigate=(next)=>{setView(next);setMenuOpen(false);};
  return <div className="app-shell">
    <aside className={`sidebar ${menuOpen?"open":""}`}>
      <a className="brand" href="#" onClick={()=>navigate("overview")}><span className="brand-mark">E</span><span><b>EFL</b><small>EGYPTIAN FANTASY LEAGUE</small></span></a>
      <div className="side-label">COMPETE</div>
      {sections.map(([id,icon,label])=><button key={id} className={`nav-link ${view===id?"active":""}`} onClick={()=>navigate(id)}><span>{icon}</span>{label}</button>)}
      <div className="sidebar-bottom"><div className="season-chip"><span className="live-dot"/><span><b>EGYPTIAN PREMIER LEAGUE</b><small>SEASON 2026</small></span></div><p>إحنا الدوري.. إحنا الحكاية!</p></div>
    </aside>
    <main className="main">
      <header className="topbar"><button className="mobile-menu" onClick={()=>setMenuOpen(!menuOpen)}>☰</button><div><span className="eyebrow">THE HOME OF EGYPTIAN FANTASY</span><h1>{titles[view]}</h1></div><div className="top-actions"><span className="season-pill">2026 SEASON</span><button className="avatar" aria-label="Profile">G</button></div></header>
      {view==="overview"?<Overview navigate={navigate}/>:<SectionPreview view={view}/>}
      <footer><b>EFL</b><span>POWERED BY MATRIX DATA EGYPT</span><span>إحنا الدوري.. إحنا الحكاية! 🏆</span></footer>
    </main>
  </div>;
}
function Overview({navigate}){
 return <>
  <section className="hero"><div className="hero-copy"><span className="eyebrow red">YOUR GAME. YOUR GLORY.</span><h2>THE RACE<br/><em>NEVER STOPS.</em></h2><p>Track the rankings. Follow every match. Own your place in the Arena.</p><div className="hero-actions"><button className="primary-btn" onClick={()=>navigate("fantasy")}>Explore Rankings <b>↗</b></button><button className="ghost-btn" onClick={()=>navigate("matches")}>Match Center</button></div></div><div className="hero-art"><div className="orbit orbit-one"/><div className="orbit orbit-two"/><div className="hero-ball">⚽</div><div className="hero-stamp">EFL<span>2026</span></div></div><div className="hero-index">01 <span>/ 03</span></div></section>
  <div className="preview-note"><span>●</span> DESIGN PREVIEW — Connect live EFL API data before public launch.</div>
  <section className="section-head"><div><span className="eyebrow">THE BIG PICTURE</span><h2>Competition at a glance</h2></div><span className="muted">EFL UNIVERSE</span></section>
  <section className="stats-grid"><article className="stat-card"><div className="stat-icon red-icon">♛</div><span>FANTASY RANKINGS</span><strong>01</strong><small>Overall & gameweek standings</small></article><article className="stat-card"><div className="stat-icon gold-icon">⚽</div><span>LEAGUE MATCHES</span><strong>02</strong><small>Fixtures, results & standings</small></article><article className="stat-card"><div className="stat-icon blue-icon">⚔</div><span>ARENA RANKINGS</span><strong>03</strong><small>Head-to-Head & XP leaderboard</small></article></section>
  <section className="content-grid"><article className="panel"><div className="panel-head"><div><span className="eyebrow">FANTASY</span><h3>Top Managers</h3></div><button className="text-btn" onClick={()=>navigate("fantasy")}>View rankings ↗</button></div><div className="table-wrap"><table><thead><tr><th>RANK</th><th>MANAGER</th><th>POINTS</th></tr></thead><tbody>{["Manager One","Manager Two","Manager Three"].map((name,i)=><tr key={name}><td><b className={`rank ${i===0?"first":""}`}>{String(i+1).padStart(2,"0")}</b></td><td><span className="manager"><i>{["AM","EF","MK"][i]}</i>{name}</span></td><td className="points">—</td></tr>)}</tbody></table></div><p className="table-foot">Connect the Fantasy leaderboard endpoint to populate this table.</p></article>
  <article className="panel arena-panel"><div className="panel-head"><div><span className="eyebrow red">ARENA</span><h3>Climb the ranks</h3></div><span className="arena-symbol">✦</span></div><div className="rank-track"><span>ROOKIE</span><b>→</b><span>ELITE</span><b>→</b><span>EFL UNREAL</span></div><p className="muted">Every Head-to-Head matchup is a chance to earn XP and rise through the Arena ranks.</p><button className="outline-btn" onClick={()=>navigate("arena")}>Explore Arena ↗</button></article></section>
 </>;
}
function SectionPreview({view}){
 const copy={fantasy:["FANTASY LEADERBOARD","Overall and gameweek rankings","Fantasy points are a separate competition ranking. Live manager data will appear here after API integration."],matches:["EGYPTIAN PREMIER LEAGUE","Fixtures, results & club standings","Follow match status, scores, and the official Egyptian Premier League table."],arena:["THE ARENA","XP leaderboard & player ranks","Arena standings are based on Arena XP earned through Head-to-Head competition."],ranks:["RANK PROGRESSION","From Rookie to EFL Unreal","Explore all nine Arena ranks and progression rules."]}[view];
 return <section className="module-panel"><span className="eyebrow red">{copy[0]}</span><h2>{copy[1]}</h2><p>{copy[2]}</p><div className="preview-note"><span>●</span> LIVE API INTEGRATION PENDING — No sample values are presented as real user data.</div><div className="empty-state"><span>✦</span><b>Competition data will appear here</b><small>Waiting for verified EFL API connection.</small></div></section>;
}
export default App;
