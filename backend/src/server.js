const cron = require('node-cron');
const app = require('./app');
const env = require('./config/env');
const prisma = require('./config/prisma');
const apiFootball = require('./services/apiFootball');
const soccerDataApi = require('./services/soccerDataApi');

async function start() {
  try {
    await prisma.$connect();
    console.log('Connected to PostgreSQL database.');
  } catch (err) {
    console.warn('Warning: Could not connect to PostgreSQL immediately:', err.message);
  }

  const isSoccerData = (env.apiSports.baseUrl || '').includes('soccerdataapi.com');
  const providerName = isSoccerData ? 'SoccerDataAPI' : 'API-Football V3';
  const providerConfigured = isSoccerData ? soccerDataApi.isConfigured : apiFootball.isConfigured;

  const server = app.listen(env.port, () => {
    console.log(`EFL API server running on http://localhost:${env.port}`);
    console.log(`${providerName} configured: ${providerConfigured}`);
  });

  if (env.enableSyncCron && providerConfigured) {
    // Refresh fixtures & live scores every 15 minutes
    cron.schedule('*/15 * * * *', async () => {
      try {
        if (isSoccerData) {
          await soccerDataApi.syncAll();
        } else {
          await apiFootball.syncFixtures();
          await apiFootball.syncStandings();
        }
        console.log(`[CRON] Synced fixtures and standings via ${providerName}.`);
      } catch (err) {
        console.error('[CRON] Sync failed:', err.message);
      }
    });
  }

  process.on('SIGINT', async () => {
    server.close();
    await prisma.$disconnect();
    process.exit(0);
  });
}

start();
