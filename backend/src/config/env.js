
require('dotenv').config();

const env = {
  port: parseInt(process.env.PORT || '4000', 10),
  nodeEnv: process.env.NODE_ENV || 'development',
  corsOrigin: process.env.CORS_ORIGIN || '*',

  jwtSecret:
    process.env.JWT_SECRET || 'efl-dev-secret-change-in-production',

  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',

  apiSports: {
    // Keep existing environment variable names for compatibility.
    key: process.env.APISPORTS_API_KEY || '',

    // SoccerDataAPI base URL
    baseUrl:
      process.env.APISPORTS_BASE_URL ||
      'https://api.soccerdataapi.com',

    // Egyptian Premier League
    leagueId: parseInt(
      process.env.LEAGUE_ID || process.env.EPL_LEAGUE_ID || '227',
      10
    ),

    // IMPORTANT: SoccerDataAPI expects a string: 2026-2027
    season:
      process.env.SEASON ||
      process.env.EPL_SEASON ||
      '2026-2027',

    cacheTtlSeconds: parseInt(
      process.env.API_CACHE_TTL_SECONDS || '900',
      10
    ),

    source: 'SoccerDataAPI',
  },

  fantasy: {
    initialBudget: parseFloat(
      process.env.FANTASY_INITIAL_BUDGET || '120.0'
    ),

    maxPlayersPerClub: parseInt(
      process.env.FANTASY_MAX_PLAYERS_PER_CLUB || '3',
      10
    ),

    squadSize: parseInt(
      process.env.FANTASY_SQUAD_SIZE || '15',
      10
    ),

    freeTransfersPerGw: parseInt(
      process.env.FANTASY_FREE_TRANSFERS_PER_GW || '1',
      10
    ),

    maxFreeTransfers: parseInt(
      process.env.FANTASY_MAX_FREE_TRANSFERS || '5',
      10
    ),

    extraTransferHit: parseInt(
      process.env.FANTASY_EXTRA_TRANSFER_HIT || '-4',
      10
    ),
  },

  enableSyncCron: process.env.ENABLE_SYNC_CRON === 'true',
};

module.exports = env;
