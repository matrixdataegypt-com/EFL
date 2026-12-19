require('dotenv').config();
const fs = require('fs');
const path = require('path');
const env = require('../config/env');
const apiFootball = require('../services/apiFootball');
const soccerDataApi = require('../services/soccerDataApi');
const prisma = require('../config/prisma');

async function main() {
  const isSoccerData = (env.apiSports.baseUrl || '').includes('soccerdataapi.com');
  if (isSoccerData) {
    console.log(`Detected SoccerDataAPI (${env.apiSports.baseUrl}) — League ID: ${env.apiSports.leagueId}`);
    const result = await soccerDataApi.syncAll();
    console.log('\n=== EFL SoccerDataAPI Import Report ===');
    console.log(JSON.stringify(result, null, 2));
    await prisma.$disconnect();
    return;
  }

  const report = {
    startedAt: new Date().toISOString(),
    config: {
      baseUrl: env.apiSports.baseUrl,
      leagueId: env.apiSports.leagueId,
      season: env.apiSports.season,
    },
    verification: null,
    results: {
      teams: null,
      standings: null,
      fixtures: null,
      players: null,
      squads: null,
    },
    failedRequests: [],
    missingDataSummary: {},
    finishedAt: null,
  };

  if (env.apiSports.leagueId !== 233) {
    console.error(`Invalid LEAGUE_ID=${env.apiSports.leagueId}. Must be 233 (API-Football V3). Never use V2 ID 8636.`);
    process.exit(1);
  }

  if (!apiFootball.isConfigured) {
    console.error('APISPORTS_API_KEY is missing in backend/.env. Aborting sync.');
    process.exit(1);
  }

  console.log('1/5 Verifying Egyptian Premier League (ID: 233, Season: 2026)...');
  const coverage = await apiFootball.verifyLeagueCoverage(233, env.apiSports.season);
  report.verification = coverage;
  if (!coverage.verified) {
    console.error('League verification failed:', coverage.message);
    process.exit(1);
  }
  console.log(`Verified: ${coverage.country} — ${coverage.name} (${coverage.season}, ${coverage.start} → ${coverage.end})`);

  console.log('2/5 Syncing teams...');
  try {
    report.results.teams = await apiFootball.syncTeams(233, env.apiSports.season);
    report.missingDataSummary.clubs = report.results.teams.missing;
  } catch (err) {
    report.failedRequests.push({ endpoint: '/teams', error: err.message });
  }

  console.log('3/5 Syncing standings...');
  try {
    report.results.standings = await apiFootball.syncStandings(233, env.apiSports.season);
  } catch (err) {
    report.failedRequests.push({ endpoint: '/standings', error: err.message });
  }

  console.log('4/5 Syncing fixtures...');
  try {
    report.results.fixtures = await apiFootball.syncFixtures(233, env.apiSports.season);
  } catch (err) {
    report.failedRequests.push({ endpoint: '/fixtures', error: err.message });
  }

  console.log('5/5 Syncing players (all pages) & team squads...');
  try {
    const playersRes = await apiFootball.syncPlayers({ leagueId: 233, season: env.apiSports.season, maxPages: 50 });
    report.results.players = playersRes;
    report.failedRequests.push(...(playersRes.failedPages || []));
    report.missingDataSummary.players = playersRes.missing;
  } catch (err) {
    report.failedRequests.push({ endpoint: '/players', error: err.message });
  }

  try {
    const squadsRes = await apiFootball.syncSquads({ season: env.apiSports.season });
    report.results.squads = squadsRes;
    report.failedRequests.push(...(squadsRes.failedRequests || []));
    report.missingDataSummary.squads = squadsRes.missing;
  } catch (err) {
    report.failedRequests.push({ endpoint: '/players/squads', error: err.message });
  }

  report.finishedAt = new Date().toISOString();

  const reportsDir = path.join(__dirname, '../../reports');
  fs.mkdirSync(reportsDir, { recursive: true });
  const reportPath = path.join(reportsDir, `import-report-${env.apiSports.leagueId}-${env.apiSports.season}.json`);
  fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));

  console.log('\n=== EFL API-Football Import Report ===');
  console.log(`Teams synced:     ${report.results.teams?.synced ?? 0} / ${report.results.teams?.total ?? 0}`);
  console.log(`Standings rows:   ${report.results.standings?.updated ?? 0}`);
  console.log(`Fixtures synced:  ${report.results.fixtures?.synced ?? 0}`);
  console.log(`Players synced:   ${report.results.players?.synced ?? 0} (pages: ${report.results.players?.pagesFetched ?? 0}/${report.results.players?.totalPages ?? 0})`);
  console.log(`Squads synced:    ${report.results.squads?.squadsFetched ?? 0} / ${report.results.squads?.totalClubs ?? 0}`);
  console.log(`Failed requests:  ${report.failedRequests.length}`);
  console.log(`Report written:   ${reportPath}`);

  await prisma.$disconnect();
}

main().catch(async (err) => {
  console.error('Sync failed:', err.message);
  await prisma.$disconnect();
  process.exit(1);
});
