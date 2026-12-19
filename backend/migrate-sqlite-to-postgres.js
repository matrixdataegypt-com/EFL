
/**
 * EFL SQLite -> Supabase PostgreSQL Migration
 * Source: prisma/dev.db
 * Target: DATABASE_URL from .env
 *
 * Safe defaults:
 * - Never deletes source data.
 * - Refuses to run if target tables contain records.
 * - Requires explicit confirmation.
 * - Uses one PostgreSQL transaction.
 */

require("dotenv").config();

const readline = require("readline");

const { PrismaClient: SQLiteClient } = require("@prisma/client");

const {
  PrismaClient: PostgresClient,
  Prisma: PgPrisma,
} = require("./generated/postgres-client");

const sqlite = new SQLiteClient();
const postgres = new PostgresClient();

const ORDER = [
  "Country",
  "Governorate",
  "Area",
  "Club",
  "Chip",
  "Reward",
  "ScoringConfig",
  "ApiCache",
  "User",
  "Gameweek",
  "Player",
  "UserProfile",
  "PlayerStatistics",
  "Fixture",
  "FantasyTeam",
  "FantasyLeague",
  "LeagueMember",
  "UserChip",
  "FantasyTeamPlayer",
  "GameweekPlayerPoints",
  "FantasyTeamGameweekScore",
  "Transfer",
  "UserReward",
  "Notification",
  "RegionalMembership",
  "RegionalCompetitionHistory",
];

const BATCH_SIZE = 250;

function delegateName(modelName) {
  return modelName[0].toLowerCase() + modelName.slice(1);
}

function askConfirmation(question) {
  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout,
  });

  return new Promise((resolve) => {
    rl.question(question, (answer) => {
      rl.close();
      resolve(answer.trim());
    });
  });
}

async function main() {
  console.log("\n====================================");
  console.log(" EFL SQLITE -> POSTGRESQL MIGRATION");
  console.log("====================================\n");

  // 1. Check destination URL without printing credentials.
  const databaseUrl = process.env.DATABASE_URL;

  if (!databaseUrl) {
    throw new Error("DATABASE_URL is missing from .env");
  }

  const parsedUrl = new URL(databaseUrl);

  if (
    !parsedUrl.hostname.includes("supabase.co") &&
    !parsedUrl.hostname.includes("supabase.com")
  ) {
    throw new Error(
      "Target URL does not look like a Supabase database. Migration stopped."
    );
  }

  console.log("Target host:", parsedUrl.hostname);

  // 2. Connect to both databases.
  await sqlite.$connect();
  await postgres.$connect();

  console.log("SQLite connection: OK");
  console.log("PostgreSQL connection: OK\n");

  // 3. Read all source records before touching the target.
  const sourceData = {};
  let sourceTotal = 0;

  console.log("Reading SQLite records...\n");

  for (const model of ORDER) {
    const delegate = delegateName(model);
    const rows = await sqlite[delegate].findMany();

    sourceData[model] = rows;
    sourceTotal += rows.length;

    console.log(`${model}: ${rows.length}`);
  }

  if (sourceTotal === 0) {
    throw new Error("SQLite source is empty. Migration stopped.");
  }

  console.log(`\nTotal SQLite records: ${sourceTotal}\n`);

  // 4. Refuse to overwrite any destination records.
  console.log("Checking PostgreSQL destination...\n");

  let destinationTotal = 0;

  for (const model of ORDER) {
    const delegate = delegateName(model);
    const count = await postgres[delegate].count();

    destinationTotal += count;

    if (count > 0) {
      throw new Error(
        `Destination table ${model} is not empty (${count} records). Migration stopped.`
      );
    }
  }

  console.log(`Destination records: ${destinationTotal}`);

  if (destinationTotal !== 0) {
    throw new Error("Destination is not empty. Migration stopped.");
  }

  // 5. Explicit confirmation.
  console.log("\nWARNING:");
  console.log("- Source SQLite database will NOT be deleted.");
  console.log("- PostgreSQL records will be inserted in one transaction.");
  console.log("- If an insertion fails, PostgreSQL transaction will roll back.");

  const answer = await askConfirmation(
    '\nType "MIGRATE EFL DATA" to start: '
  );

  if (answer !== "MIGRATE EFL DATA") {
    console.log("\nMigration cancelled. No data was changed.");
    return;
  }

  // 6. Insert all records in dependency order.
  console.log("\nStarting migration...\n");

  const expectedCounts = {};

  for (const model of ORDER) {
    expectedCounts[model] = sourceData[model].length;
  }

  await postgres.$transaction(
    async (tx) => {
      for (const model of ORDER) {
        const delegate = delegateName(model);
        const rows = sourceData[model];

        if (rows.length === 0) {
          console.log(`${model}: skipped (0 records)`);
          continue;
        }

        // Identify nullable JSON fields from Prisma DMMF.
        const modelMetadata = PgPrisma.dmmf.datamodel.models.find(
          (item) => item.name === model
        );

        if (!modelMetadata) {
          throw new Error(`Prisma metadata missing for ${model}`);
        }

        const nullableJsonFields = new Set(
          modelMetadata.fields
            .filter(
              (field) =>
                field.kind === "scalar" &&
                field.type === "Json" &&
                !field.isRequired
            )
            .map((field) => field.name)
        );

        for (let start = 0; start < rows.length; start += BATCH_SIZE) {
          const batch = rows.slice(start, start + BATCH_SIZE);

          const data = batch.map((row) => {
            const record = { ...row };

            // Convert nullable JSON nulls to PostgreSQL DB NULL.
            for (const field of nullableJsonFields) {
              if (record[field] === null) {
                record[field] = PgPrisma.DbNull;
              }
            }

            return record;
          });

          await tx[delegate].createMany({ data });
        }

        const inserted = await tx[delegate].count();

        if (inserted !== expectedCounts[model]) {
          throw new Error(
            `${model}: expected ${expectedCounts[model]}, found ${inserted}`
          );
        }

        console.log(`${model}: ${inserted} inserted and verified`);
      }

      // 7. Verify every table before transaction commit.
      console.log("\nVerifying all tables inside transaction...\n");

      let verifiedTotal = 0;

      for (const model of ORDER) {
        const delegate = delegateName(model);
        const actual = await tx[delegate].count();
        const expected = expectedCounts[model];

        if (actual !== expected) {
          throw new Error(
            `Verification failed for ${model}: expected ${expected}, found ${actual}`
          );
        }

        verifiedTotal += actual;
      }

      if (verifiedTotal !== sourceTotal) {
        throw new Error(
          `Total mismatch: source=${sourceTotal}, target=${verifiedTotal}`
        );
      }

      console.log(`Verified total: ${verifiedTotal}`);
      console.log("All table counts match.");
    },
    {
      maxWait: 15000,
      timeout: 120000,
    }
  );

  // 8. Final verification after commit.
  console.log("\n====================================");
  console.log(" MIGRATION COMPLETED SUCCESSFULLY");
  console.log("====================================");

  console.log(`SQLite records:     ${sourceTotal}`);
  console.log(`PostgreSQL records: ${sourceTotal}`);
  console.log("Source SQLite database: preserved");
}

main()
  .catch((error) => {
    console.error("\nMIGRATION FAILED:");
    console.error(error.message || error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await Promise.allSettled([
      sqlite.$disconnect(),
      postgres.$disconnect(),
    ]);
  });
