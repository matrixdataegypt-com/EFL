const { PrismaClient } = require("@prisma/client");

const prisma = new PrismaClient();

async function main() {
  const integrity = await prisma.$queryRawUnsafe(
    "PRAGMA integrity_check"
  );

  const foreignKeys = await prisma.$queryRawUnsafe(
    "PRAGMA foreign_key_check"
  );

  console.log("DATABASE INTEGRITY:");
  console.log(integrity);

  console.log("\nFOREIGN KEY VIOLATIONS:");
  console.log(foreignKeys);

  console.log("\nForeign key violations count:", foreignKeys.length);
}

main()
  .catch(console.error)
  .finally(() => prisma.$disconnect());