-- CreateTable
CREATE TABLE "xp_levels" (
    "id" TEXT NOT NULL,
    "level" INTEGER NOT NULL,
    "name" TEXT NOT NULL,
    "name_ar" TEXT NOT NULL,
    "min_xp" INTEGER NOT NULL,
    "badge_color" TEXT NOT NULL DEFAULT '#D6A63C',
    "badge_icon" TEXT NOT NULL DEFAULT 'star',
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "xp_levels_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "xp_h2h_config" (
    "id" TEXT NOT NULL DEFAULT 'default',
    "rules_json" JSONB NOT NULL,
    "active_season_number" INTEGER NOT NULL DEFAULT 2026,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "xp_h2h_config_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_xp_profiles" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "lifetime_xp" INTEGER NOT NULL DEFAULT 0,
    "season_xp" INTEGER NOT NULL DEFAULT 0,
    "current_level" INTEGER NOT NULL DEFAULT 1,
    "current_streak" INTEGER NOT NULL DEFAULT 0,
    "best_streak" INTEGER NOT NULL DEFAULT 0,
    "total_h2h_wins" INTEGER NOT NULL DEFAULT 0,
    "total_h2h_draws" INTEGER NOT NULL DEFAULT 0,
    "total_h2h_losses" INTEGER NOT NULL DEFAULT 0,
    "season_number" INTEGER NOT NULL DEFAULT 2026,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "user_xp_profiles_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "xp_transactions" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "amount" INTEGER NOT NULL,
    "type" TEXT NOT NULL,
    "category" TEXT NOT NULL DEFAULT 'LIFETIME_AND_SEASON',
    "season_number" INTEGER NOT NULL DEFAULT 2026,
    "reference_type" TEXT,
    "reference_id" TEXT,
    "idempotency_key" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "admin_id" TEXT,
    "reason" TEXT,
    "reversed_tx_id" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "xp_transactions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_achievements" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "code" TEXT NOT NULL,
    "season_number" INTEGER NOT NULL DEFAULT 0,
    "xp_awarded" INTEGER NOT NULL,
    "match_id" TEXT,
    "unlocked_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_achievements_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "h2h_seasons" (
    "id" TEXT NOT NULL,
    "season_number" INTEGER NOT NULL,
    "name" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'ACTIVE',
    "champion_user_id" TEXT,
    "started_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ended_at" TIMESTAMP(3),

    CONSTRAINT "h2h_seasons_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "h2h_matches" (
    "id" TEXT NOT NULL,
    "season_id" TEXT NOT NULL,
    "gameweek_id" TEXT NOT NULL,
    "player_a_id" TEXT NOT NULL,
    "player_b_id" TEXT NOT NULL,
    "team_a_fantasy_points" INTEGER NOT NULL DEFAULT 0,
    "team_b_fantasy_points" INTEGER NOT NULL DEFAULT 0,
    "winner_id" TEXT,
    "is_draw" BOOLEAN NOT NULL DEFAULT false,
    "status" TEXT NOT NULL DEFAULT 'SCHEDULED',
    "is_suspicious" BOOLEAN NOT NULL DEFAULT false,
    "suspicious_reason" TEXT,
    "xp_processed" BOOLEAN NOT NULL DEFAULT false,
    "officialized_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "h2h_matches_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "h2h_standings" (
    "id" TEXT NOT NULL,
    "season_id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "played" INTEGER NOT NULL DEFAULT 0,
    "wins" INTEGER NOT NULL DEFAULT 0,
    "draws" INTEGER NOT NULL DEFAULT 0,
    "losses" INTEGER NOT NULL DEFAULT 0,
    "h2h_points" INTEGER NOT NULL DEFAULT 0,
    "fantasy_points_for" INTEGER NOT NULL DEFAULT 0,
    "fantasy_points_against" INTEGER NOT NULL DEFAULT 0,
    "points_diff" INTEGER NOT NULL DEFAULT 0,
    "rank" INTEGER,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "h2h_standings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "leaderboard_snapshots" (
    "id" TEXT NOT NULL,
    "board_type" TEXT NOT NULL,
    "season_number" INTEGER NOT NULL DEFAULT 2026,
    "gameweek_number" INTEGER,
    "user_id" TEXT NOT NULL,
    "rank" INTEGER NOT NULL,
    "score" INTEGER NOT NULL,
    "metadata_json" JSONB,
    "recorded_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "leaderboard_snapshots_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "xp_levels_level_key" ON "xp_levels"("level");

-- CreateIndex
CREATE UNIQUE INDEX "user_xp_profiles_user_id_key" ON "user_xp_profiles"("user_id");

-- CreateIndex
CREATE INDEX "user_xp_profiles_lifetime_xp_idx" ON "user_xp_profiles"("lifetime_xp" DESC);

-- CreateIndex
CREATE INDEX "user_xp_profiles_season_xp_idx" ON "user_xp_profiles"("season_xp" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "xp_transactions_idempotency_key_key" ON "xp_transactions"("idempotency_key");

-- CreateIndex
CREATE INDEX "xp_transactions_user_id_created_at_idx" ON "xp_transactions"("user_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "xp_transactions_season_number_idx" ON "xp_transactions"("season_number");

-- CreateIndex
CREATE INDEX "user_achievements_user_id_idx" ON "user_achievements"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "user_achievements_user_id_code_season_number_key" ON "user_achievements"("user_id", "code", "season_number");

-- CreateIndex
CREATE UNIQUE INDEX "h2h_seasons_season_number_key" ON "h2h_seasons"("season_number");

-- CreateIndex
CREATE INDEX "h2h_matches_season_id_gameweek_id_idx" ON "h2h_matches"("season_id", "gameweek_id");

-- CreateIndex
CREATE INDEX "h2h_matches_player_a_id_idx" ON "h2h_matches"("player_a_id");

-- CreateIndex
CREATE INDEX "h2h_matches_player_b_id_idx" ON "h2h_matches"("player_b_id");

-- CreateIndex
CREATE UNIQUE INDEX "h2h_matches_season_id_gameweek_id_player_a_id_player_b_id_key" ON "h2h_matches"("season_id", "gameweek_id", "player_a_id", "player_b_id");

-- CreateIndex
CREATE INDEX "h2h_standings_season_id_h2h_points_points_diff_fantasy_poin_idx" ON "h2h_standings"("season_id", "h2h_points" DESC, "points_diff" DESC, "fantasy_points_for" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "h2h_standings_season_id_user_id_key" ON "h2h_standings"("season_id", "user_id");

-- CreateIndex
CREATE INDEX "leaderboard_snapshots_board_type_season_number_gameweek_num_idx" ON "leaderboard_snapshots"("board_type", "season_number", "gameweek_number");

-- AddForeignKey
ALTER TABLE "user_xp_profiles" ADD CONSTRAINT "user_xp_profiles_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "xp_transactions" ADD CONSTRAINT "xp_transactions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_achievements" ADD CONSTRAINT "user_achievements_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_achievements" ADD CONSTRAINT "user_achievements_match_id_fkey" FOREIGN KEY ("match_id") REFERENCES "h2h_matches"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_seasons" ADD CONSTRAINT "h2h_seasons_champion_user_id_fkey" FOREIGN KEY ("champion_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_matches" ADD CONSTRAINT "h2h_matches_season_id_fkey" FOREIGN KEY ("season_id") REFERENCES "h2h_seasons"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_matches" ADD CONSTRAINT "h2h_matches_gameweek_id_fkey" FOREIGN KEY ("gameweek_id") REFERENCES "gameweeks"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_matches" ADD CONSTRAINT "h2h_matches_player_a_id_fkey" FOREIGN KEY ("player_a_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_matches" ADD CONSTRAINT "h2h_matches_player_b_id_fkey" FOREIGN KEY ("player_b_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_matches" ADD CONSTRAINT "h2h_matches_winner_id_fkey" FOREIGN KEY ("winner_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_standings" ADD CONSTRAINT "h2h_standings_season_id_fkey" FOREIGN KEY ("season_id") REFERENCES "h2h_seasons"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "h2h_standings" ADD CONSTRAINT "h2h_standings_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "leaderboard_snapshots" ADD CONSTRAINT "leaderboard_snapshots_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
