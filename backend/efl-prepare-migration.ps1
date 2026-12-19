$ErrorActionPreference = "Stop"

if (-not (Test-Path ".\prisma\schema.prisma")) {
  throw "Run this script from E:\EFL\backend. prisma\schema.prisma was not found."
}
if (-not (Test-Path ".\prisma\schema.postgres.prisma")) {
  throw "prisma\schema.postgres.prisma was not found."
}

function New-MigrationSchema(
  [string]$SourcePath,
  [string]$DestinationPath,
  [string]$ClientOutput
) {
  $content = Get-Content $SourcePath -Raw
  $pattern = 'generator client\s*\{[\s\S]*?\}'
  $replacement = @"
generator client {
  provider = "prisma-client-js"
  output   = "$ClientOutput"
}
"@
  $updated = [regex]::Replace($content, $pattern, $replacement, 1)
  if ($updated -eq $content) {
    throw "Could not find generator client block in $SourcePath"
  }
  Set-Content -Path $DestinationPath -Value $updated -Encoding UTF8
}

New-MigrationSchema ".\prisma\schema.prisma" ".\prisma\schema.sqlite-migration.prisma" "../generated/sqlite-client"
New-MigrationSchema ".\prisma\schema.postgres.prisma" ".\prisma\schema.pg-migration.prisma" "../generated/postgres-client"

Write-Host "`nGenerating isolated SQLite client..."
npx prisma generate --schema ".\prisma\schema.sqlite-migration.prisma"
if ($LASTEXITCODE -ne 0) { throw "SQLite Prisma client generation failed." }

Write-Host "`nGenerating isolated PostgreSQL client..."
npx prisma generate --schema ".\prisma\schema.pg-migration.prisma"
if ($LASTEXITCODE -ne 0) { throw "PostgreSQL Prisma client generation failed." }

Write-Host "`nBoth migration clients generated."
Write-Host "Next, run: node .\migrate-sqlite-to-postgres.js"
