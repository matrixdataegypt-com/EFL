import { useCallback, useEffect, useState } from "react";
import "./styles.css";
const API_BASE = (import.meta.env.VITE_API_URL || "https://efl-production-1a0caa59.up.railway.app").replace(/\/$/, "");
const NAV = [["overview","▦","Overview"],["fantasy","♛","Fantasy Rankings"],["matches","◷","Match Center"],["arena","⚔","Arena Rankings"],["ranks","✦","Ranks & XP"]];
const TITLES = Object.fromEntries(NAV.map(([id,,label])=>[id,label]));
async function getJson(path, signal) {
 const response=await fetch(API_BASE+"/api/v1/public/"+path,{signal,headers:{Accept:"application/json"}});
 const body=await response.json().catch(()=>null);
 if(!response.ok||body?.success!==true)throw new Error(body?.error?.message||"Request failed ("+response.status+")");
 return body.data;
}
function usePublicData(view){
 const [data,setData]=useState(null),[loading,setLoading]=useState(true),[error,setError]=useState("");
 const load=useCallback(async(signal)=>{setLoading(true);setError("");try{
  const path=view==="fantasy"?"fantasy":view==="matches"?"fixtures?limit=50":view==="arena"?"arena":view==="overview"?"clubs":"gameweeks";
  setData(await getJson(path,signal));
 }catch(e){if(e.name!=="AbortError")setError(e.message||"Unable to load data.");}finally{if(!signal.aborted)setLoading(false);}},[view]);
 useEffect(()=>{const c=new AbortController();load(c.signal);return()=>c.abort();},[load]);
 return {data,loading,error,retry:()=>{const c=new AbortController();load(c.signal);}};
}
function App(){
 const [view,setView]=useState("overview"),[menuOpen,setMenuOpen]=useState(false);
 const navigate=(next)=>{setView(next);setMenuOpen(false);};
 return <div className="app-shell"><aside className={"sidebar "+(menuOpen?"open":"")}>
  <a className="brand" href="#" onClick={e=>{e.preventDefault();navigate("overview")}}><span className="brand-mark">E</span><span><b>EFL</b><small>EGYPTIAN FANTASY LEAGUE</small></span></a>
  <div className="side-label">COMPETE</div>{NAV.map(([id,icon,label])=><button key={id} className={"nav-link "+(view===id?"active":"")} onClick={()=>navigate(id)}><span>{icon}</span>{label}</button>)}
  <div className="sidebar-bottom"><div className="season-chip"><span className="live-dot"/><span><b>EGYPTIAN PREMIER LEAGUE</b><small>SEASON 2026</small></span></div><p>إحنا الدوري.. إحنا الحكاية!</p></div>
 </aside><main className="main"><header className="topbar"><button className="mobile-menu" onClick={()=>setMenuOpen(!menuOpen)} aria-label="Toggle menu">☰</button><div><span className="eyebrow">THE HOME OF EGYPTIAN FANTASY</span><h1>{TITLES[view]}</h1></div><div className="top-actions"><span className="season-pill">2026 SEASON</span><span className="avatar">E</span></div></header><LiveSection view={view} navigate={navigate}/><footer><b>EFL</b><span>POWERED BY MATRIX DATA EGYPT</span><span>إحنا الدوري.. إحنا الحكاية! 🏆</span></footer></main></div>;
}
function LiveSection({view,navigate}){
 const {data,loading,error,retry}=usePublicData(view);
 if(loading)return <section className="module-panel"><span className="eyebrow red">EFL LIVE DATA</span><h2>{TITLES[view]}</h2><Loading/></section>;
 if(error)return <section className="module-panel"><span className="eyebrow red">CONNECTION ISSUE</span><h2>We couldn't load the data</h2><p>{error}</p><button className="primary-btn" onClick={retry}>Try again ↻</button><p className="muted">Check the API URL and public endpoint availability.</p></section>;
 if(view==="overview")return <Overview clubs={data||[]} navigate={navigate}/>;
 if(view==="fantasy")return <Fantasy data={data}/>;
 if(view==="matches")return <Matches data={data}/>;
 if(view==="arena")return <Arena data={data}/>;
 return <Ranks/>;
}
function Overview({clubs,navigate}){
 return <><section className="hero"><div className="hero-copy"><span className="eyebrow red">YOUR GAME. YOUR GLORY.</span><h2>THE RACE<br/><em>NEVER STOPS.</em></h2><p>Track the rankings. Follow every match. Own your place in the Arena.</p><div className="hero-actions"><button className="primary-btn" onClick={()=>navigate("fantasy")}>Explore Rankings <b>↗</b></button><button className="ghost-btn" onClick={()=>navigate("matches")}>Match Center</button></div></div><div className="hero-art"><div className="orbit orbit-one"/><div className="orbit orbit-two"/><div className="hero-ball">⚽</div><div className="hero-stamp">EFL<span>2026</span></div></div><div className="hero-index">01 <span>/ 03</span></div></section>
 <div className="preview-note"><span>●</span> CONNECTED TO EFL PUBLIC API</div><section className="section-head"><div><span className="eyebrow">THE BIG PICTURE</span><h2>Competition at a glance</h2></div><span className="muted">EFL UNIVERSE</span></section>
 <section className="stats-grid"><article className="stat-card"><div className="stat-icon red-icon">♛</div><span>FANTASY RANKINGS</span><strong>01</strong><small>Overall & gameweek standings</small><button className="card-link" onClick={()=>navigate("fantasy")}>Open leaderboard ↗</button></article><article className="stat-card"><div className="stat-icon gold-icon">⚽</div><span>EGYPTIAN CLUBS</span><strong>{clubs.length}</strong><small>Clubs in the current league table</small><button className="card-link" onClick={()=>navigate("matches")}>Match Center ↗</button></article><article className="stat-card"><div className="stat-icon blue-icon">⚔</div><span>ARENA RANKINGS</span><strong>03</strong><small>Head-to-Head & XP leaderboard</small><button className="card-link" onClick={()=>navigate("arena")}>Open Arena ↗</button></article></section>
 <section className="content-grid"><article className="panel"><div className="panel-head"><div><span className="eyebrow">EGYPTIAN PREMIER LEAGUE</span><h3>Club standings</h3></div><button className="text-btn" onClick={()=>navigate("matches")}>Full table ↗</button></div><ClubTable rows={clubs.slice(0,5)}/></article><article className="panel arena-panel"><div className="panel-head"><div><span className="eyebrow red">ARENA</span><h3>Climb the ranks</h3></div><span className="arena-symbol">✦</span></div><div className="rank-track"><span>ROOKIE</span><b>→</b><span>ELITE</span><b>→</b><span>EFL UNREAL</span></div><p className="muted">Earn XP through Head-to-Head competition and rise through nine Arena ranks.</p><button className="outline-btn" onClick={()=>navigate("arena")}>Explore Arena ↗</button></article></section></>;
}
function PageIntro({eyebrow,title,description,children}){return <section className="module-panel"><span className="eyebrow red">{eyebrow}</span><h2>{title}</h2><p>{description}</p>{children}</section>}
function Empty({label}){return <div className="empty-state"><span>✦</span><b>{label||"No data available yet"}</b><small>There is no published information to show right now.</small></div>}
function Fantasy({data}){
 const [gw,setGw]=useState("overall"),[rows,setRows]=useState(data?.items||[]),[busy,setBusy]=useState(false),[message,setMessage]=useState("");
 useEffect(()=>setRows(data?.items||[]),[data]);
 async function changeGw(value){setGw(value);setBusy(true);setMessage("");try{const result=await getJson(value==="overall"?"fantasy":"fantasy?gameweek="+encodeURIComponent(value));setRows(result.items||[]);}catch(e){setMessage(e.message);}finally{setBusy(false);}}
 return <PageIntro eyebrow="FANTASY LEADERBOARD" title="The managers' table" description="Fantasy standings are ranked by total fantasy points. Select a gameweek to see its separate leaderboard."><div className="toolbar"><label htmlFor="gwSelect">Leaderboard</label><select id="gwSelect" value={gw} onChange={e=>changeGw(e.target.value)}><option value="overall">Overall</option>{Array.from({length:50},(_,i)=><option key={i+1} value={i+1}>Gameweek {i+1}</option>)}</select></div>{message&&<p className="inline-error">{message}</p>}{busy?<Loading/>:rows.length?<FantasyTable rows={rows}/>:<Empty label="No public fantasy teams yet"/>}</PageIntro>;
}
function FantasyTable({rows}){return <div className="table-wrap"><table><thead><tr><th>RANK</th><th>MANAGER / TEAM</th><th>FAVORITE CLUB</th><th>POINTS</th></tr></thead><tbody>{rows.map((r,i)=><tr key={r.username||r.teamName+i}><td><b className={"rank "+(i===0?"first":"")}>{String(r.rank||i+1).padStart(2,"0")}</b></td><td><span className="manager"><Avatar src={r.avatarUrl} name={r.manager}/><span><b>{r.manager}</b><small>{r.teamName}</small></span></span></td><td>{r.favoriteClub?.name||"—"}</td><td className="points">{r.points}</td></tr>)}</tbody></table></div>}
function ClubTable({rows}){if(!rows.length)return <Empty label="League standings are not available"/>;return <div className="table-wrap"><table><thead><tr><th>POS</th><th>CLUB</th><th>P</th><th>GD</th><th>PTS</th></tr></thead><tbody>{rows.map((r,i)=><tr key={r.id}><td><b className={"rank "+(i===0?"first":"")}>{r.rank||i+1}</b></td><td><span className="manager"><Avatar src={r.logoUrl} name={r.shortCode||r.name}/><b>{r.name}</b></span></td><td>{r.played}</td><td>{(r.goalsFor||0)-(r.goalsAgainst||0)}</td><td className="points">{r.points}</td></tr>)}</tbody></table></div>}
function Matches({data}){const [tab,setTab]=useState("table");return <PageIntro eyebrow="EGYPTIAN PREMIER LEAGUE" title="Match Center" description="Follow fixtures, results and official club standings."><div className="segmented"><button className={tab==="table"?"selected":""} onClick={()=>setTab("table")}>Club standings</button><button className={tab==="fixtures"?"selected":""} onClick={()=>setTab("fixtures")}>Fixtures & results</button></div>{tab==="table"?<ClubStandings/>:(data?.items||[]).length?<div className="fixture-list">{data.items.map(f=><Fixture key={f.id} item={f}/>)}</div>:<Empty label="No fixtures are published yet"/>}</PageIntro>}
function ClubStandings(){const [clubs,setClubs]=useState([]),[error,setError]=useState("");useEffect(()=>{const c=new AbortController();getJson("clubs",c.signal).then(setClubs).catch(e=>{if(e.name!=="AbortError")setError(e.message)});return()=>c.abort()},[]);if(error)return <p className="inline-error">{error}</p>;return clubs.length?<ClubTable rows={clubs}/>:<Loading/>}
function Fixture({item}){const status={NS:"UPCOMING",LIVE:"LIVE",HT:"HALF TIME",FT:"FULL TIME",PST:"POSTPONED",CANC:"CANCELLED",SUSP:"SUSPENDED"}[item.status]||item.status;return <article className="fixture-card"><div className="fixture-meta"><span>GW {item.gameweek?.number??"—"}</span><span className={item.status==="LIVE"?"live-label":""}>{status}{item.minute?" · "+item.minute+"'":""}</span><time>{new Date(item.kickoff).toLocaleString()}</time></div><div className="fixture-teams"><span>{item.homeClub?.name||"Home"}</span><b>{item.homeScore??"—"} : {item.awayScore??"—"}</b><span>{item.awayClub?.name||"Away"}</span></div>{item.venue&&<small className="muted">{item.venue}</small>}</article>}
function Arena({data}){const rows=data?.items||[];return <PageIntro eyebrow="THE ARENA" title="XP leaderboard" description="Arena ranking is based on XP earned in Head-to-Head competition, separate from Fantasy Points and club standings.">{rows.length?<div className="table-wrap"><table><thead><tr><th>RANK</th><th>PLAYER</th><th>ARENA RANK</th><th>SEASON XP</th><th>W-D-L</th></tr></thead><tbody>{rows.map((r,i)=><tr key={r.username||i}><td><b className={"rank "+(i===0?"first":"")}>{String(r.rank||i+1).padStart(2,"0")}</b></td><td><span className="manager"><Avatar src={r.avatarUrl} name={r.manager}/><b>{r.manager}</b></span></td><td><span className="rank-pill">{r.rankInfo?.name||"Rookie"}</span></td><td className="points">{r.xp}</td><td>{r.wins}-{r.draws}-{r.losses}</td></tr>)}</tbody></table></div>:<Empty label="No Arena XP rankings yet"/>}</PageIntro>}
function Ranks(){const ranks=[["Rookie",0],["Contender",250],["Rising Star",700],["Playmaker",1500],["Tactician",2800],["Elite",4500],["Master",7000],["Legend",10500],["EFL Unreal",15000]];return <PageIntro eyebrow="ARENA PROGRESSION" title="Nine ranks. One journey." description="Arena XP progression thresholds used by the EFL Arena ranking system."><div className="rank-grid">{ranks.map(([name,xp],i)=><article className="rank-card" key={name}><span>{String(i+1).padStart(2,"0")}</span><b>{name}</b><small>{xp.toLocaleString()} XP</small></article>)}</div></PageIntro>}
function Avatar({src,name}){return src?<img className="mini-avatar" src={src} alt="" loading="lazy" referrerPolicy="no-referrer"/>:<i className="mini-avatar fallback-avatar">{(name||"E").slice(0,2).toUpperCase()}</i>}
function Loading(){return <div className="loading-state"><span className="spinner"/><p>Loading official EFL data…</p></div>}
export default App;
