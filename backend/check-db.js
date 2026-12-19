const { PrismaClient } = require("@prisma/client");

const prisma = new PrismaClient();

async function main() {
  const models = [
    "user", "userProfile", "club", "player",
    "playerStatistics", "gameweek", "fixture",
    "fantasyTeam", "fantasyTeamPlayer",
    "gameweekPlayerPoints", "fantasyTeamGameweekScore",
    "transfer", "fantasyLeague", "leagueMember",
    "chip", "userChip", "reward", "userReward",
    "notification", "scoringConfig", "apiCache",
    "country", "governorate", "area",
    "regionalMembership", "regionalCompetitionHistory"
  ];

  for (const model of models) {
    try {
      const count = await prisma[model].count();
      console.log(`${model}: ${count}`);
    } catch (error) {
      console.log(`${model}: ERROR - ${error.message}`);
    }
  }
}

main()
  .catch(console.error)
  .finally(() => prisma.$disconnect());
