-- CreateSchema
CREATE SCHEMA IF NOT EXISTS "public";

-- CreateEnum
CREATE TYPE "PlayerPosition" AS ENUM ('GK', 'DEF', 'MID', 'FWD');

-- CreateEnum
CREATE TYPE "PlayerStatus" AS ENUM ('FIT', 'DOUBTFUL', 'INJURED', 'SUSPENDED', 'UNAVAILABLE');

-- CreateEnum
CREATE TYPE "FixtureStatus" AS ENUM ('NS', 'LIVE', 'HT', 'FT', 'PST', 'CANC', 'SUSP');

-- CreateEnum
CREATE TYPE "LeagueType" AS ENUM ('PRIVATE', 'GLOBAL', 'H2H');

-- CreateEnum
CREATE TYPE "ChipCode" AS ENUM ('WILDCARD', 'FREE_HIT', 'TRIPLE_CAPTAIN', 'BENCH_BOOST');

-- CreateEnum
CREATE TYPE "RewardStatus" AS ENUM ('ACTIVE', 'UPCOMING', 'COMPLETED');

-- CreateEnum
CREATE TYPE "NotificationType" AS ENUM ('DEADLINE', 'MATCH_LIVE', 'PRICE_CHANGE', 'LEAGUE', 'REWARD', 'SYSTEM');

-- CreateEnum
CREATE TYPE "GameweekStatus" AS ENUM ('UPCOMING', 'LIVE', 'FINISHED');

-- CreateTable
CREATE TABLE "users" (
    "id" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "username" TEXT,
    "phone" TEXT,
    "password_hash" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'USER',
    "is_verified" BOOLEAN NOT NULL DEFAULT false,
    "is_suspended" BOOLEAN NOT NULL DEFAULT false,
    "otp_code" TEXT,
    "otp_expires_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_profiles" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "full_name" TEXT NOT NULL,
    "avatar_url" TEXT,
    "favorite_club_id" TEXT,
    "preferred_language" TEXT NOT NULL DEFAULT 'en',
    "dark_mode" BOOLEAN NOT NULL DEFAULT false,
    "public_visibility" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "user_profiles_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "clubs" (
    "id" TEXT NOT NULL,
    "api_team_id" INTEGER,
    "name" TEXT NOT NULL,
    "name_ar" TEXT,
    "short_code" TEXT NOT NULL,
    "logo_url" TEXT,
    "primary_color" TEXT NOT NULL DEFAULT '#172B45',
    "venue" TEXT,
    "founded" INTEGER,
    "season" INTEGER NOT NULL DEFAULT 2026,
    "rank" INTEGER,
    "played" INTEGER NOT NULL DEFAULT 0,
    "won" INTEGER NOT NULL DEFAULT 0,
    "drawn" INTEGER NOT NULL DEFAULT 0,
    "lost" INTEGER NOT NULL DEFAULT 0,
    "goals_for" INTEGER NOT NULL DEFAULT 0,
    "goals_against" INTEGER NOT NULL DEFAULT 0,
    "points" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "clubs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "players" (
    "id" TEXT NOT NULL,
    "api_player_id" INTEGER,
    "club_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "display_name" TEXT NOT NULL,
    "name_ar" TEXT,
    "position" "PlayerPosition" NOT NULL,
    "shirt_number" INTEGER,
    "photo_url" TEXT,
    "nationality" TEXT,
    "age" INTEGER,
    "rating" INTEGER NOT NULL DEFAULT 70,
    "price" DOUBLE PRECISION NOT NULL DEFAULT 5.0,
    "start_price" DOUBLE PRECISION NOT NULL DEFAULT 5.0,
    "status" "PlayerStatus" NOT NULL DEFAULT 'FIT',
    "chance_of_playing" INTEGER NOT NULL DEFAULT 100,
    "news" TEXT,
    "total_points" INTEGER NOT NULL DEFAULT 0,
    "form" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    "ownership_pct" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    "net_transfers_gw" INTEGER NOT NULL DEFAULT 0,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "players_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "player_statistics" (
    "id" TEXT NOT NULL,
    "player_id" TEXT NOT NULL,
    "season" INTEGER NOT NULL DEFAULT 2026,
    "appearances" INTEGER NOT NULL DEFAULT 0,
    "minutes" INTEGER NOT NULL DEFAULT 0,
    "goals" INTEGER NOT NULL DEFAULT 0,
    "assists" INTEGER NOT NULL DEFAULT 0,
    "clean_sheets" INTEGER NOT NULL DEFAULT 0,
    "goals_conceded" INTEGER NOT NULL DEFAULT 0,
    "saves" INTEGER NOT NULL DEFAULT 0,
    "penalties_saved" INTEGER NOT NULL DEFAULT 0,
    "penalties_missed" INTEGER NOT NULL DEFAULT 0,
    "yellow_cards" INTEGER NOT NULL DEFAULT 0,
    "red_cards" INTEGER NOT NULL DEFAULT 0,
    "own_goals" INTEGER NOT NULL DEFAULT 0,
    "bonus_points" INTEGER NOT NULL DEFAULT 0,
    "expected_goals" DOUBLE PRECISION,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "player_statistics_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "gameweeks" (
    "id" TEXT NOT NULL,
    "number" INTEGER NOT NULL,
    "name" TEXT NOT NULL,
    "season" INTEGER NOT NULL DEFAULT 2026,
    "deadline" TIMESTAMP(3) NOT NULL,
    "status" "GameweekStatus" NOT NULL DEFAULT 'UPCOMING',
    "is_current" BOOLEAN NOT NULL DEFAULT false,
    "average_score" DOUBLE PRECISION NOT NULL DEFAULT 0,
    "highest_score" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "gameweeks_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "fixtures" (
    "id" TEXT NOT NULL,
    "api_fixture_id" INTEGER NOT NULL,
    "gameweek_id" TEXT NOT NULL,
    "home_club_id" TEXT NOT NULL,
    "away_club_id" TEXT NOT NULL,
    "kickoff" TIMESTAMP(3) NOT NULL,
    "venue" TEXT,
    "status" "FixtureStatus" NOT NULL DEFAULT 'NS',
    "minute" INTEGER,
    "home_score" INTEGER,
    "away_score" INTEGER,
    "home_ht_score" INTEGER,
    "away_ht_score" INTEGER,
    "home_fdr" INTEGER NOT NULL DEFAULT 3,
    "away_fdr" INTEGER NOT NULL DEFAULT 3,
    "events_json" JSONB,
    "stats_json" JSONB,
    "lineups_json" JSONB,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "fixtures_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "fantasy_teams" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "formation" TEXT NOT NULL DEFAULT '3-4-3',
    "bank" DOUBLE PRECISION NOT NULL DEFAULT 120.0,
    "squad_value" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    "total_points" INTEGER NOT NULL DEFAULT 0,
    "overall_rank" INTEGER,
    "free_transfers" INTEGER NOT NULL DEFAULT 1,
    "transfers_made" INTEGER NOT NULL DEFAULT 0,
    "total_hits" INTEGER NOT NULL DEFAULT 0,
    "captain_id" TEXT,
    "vice_captain_id" TEXT,
    "is_confirmed" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "fantasy_teams_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "fantasy_team_players" (
    "id" TEXT NOT NULL,
    "fantasy_team_id" TEXT NOT NULL,
    "player_id" TEXT NOT NULL,
    "is_starting" BOOLEAN NOT NULL DEFAULT true,
    "bench_order" INTEGER,
    "purchase_price" DOUBLE PRECISION NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "fantasy_team_players_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "gameweek_player_points" (
    "id" TEXT NOT NULL,
    "gameweek_id" TEXT NOT NULL,
    "player_id" TEXT NOT NULL,
    "fixture_id" TEXT,
    "minutes" INTEGER NOT NULL DEFAULT 0,
    "goals" INTEGER NOT NULL DEFAULT 0,
    "assists" INTEGER NOT NULL DEFAULT 0,
    "clean_sheet" BOOLEAN NOT NULL DEFAULT false,
    "goals_conceded" INTEGER NOT NULL DEFAULT 0,
    "saves" INTEGER NOT NULL DEFAULT 0,
    "penalties_saved" INTEGER NOT NULL DEFAULT 0,
    "penalties_missed" INTEGER NOT NULL DEFAULT 0,
    "yellow_cards" INTEGER NOT NULL DEFAULT 0,
    "red_cards" INTEGER NOT NULL DEFAULT 0,
    "own_goals" INTEGER NOT NULL DEFAULT 0,
    "bonus_points" INTEGER NOT NULL DEFAULT 0,
    "total_points" INTEGER NOT NULL DEFAULT 0,
    "is_provisional" BOOLEAN NOT NULL DEFAULT true,
    "breakdown_json" JSONB,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "gameweek_player_points_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "fantasy_team_gameweek_scores" (
    "id" TEXT NOT NULL,
    "fantasy_team_id" TEXT NOT NULL,
    "gameweek_id" TEXT NOT NULL,
    "raw_points" INTEGER NOT NULL DEFAULT 0,
    "bench_points" INTEGER NOT NULL DEFAULT 0,
    "transfer_hits" INTEGER NOT NULL DEFAULT 0,
    "net_points" INTEGER NOT NULL DEFAULT 0,
    "rank" INTEGER,
    "chip_used" "ChipCode",
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "fantasy_team_gameweek_scores_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transfers" (
    "id" TEXT NOT NULL,
    "fantasy_team_id" TEXT NOT NULL,
    "gameweek_id" TEXT NOT NULL,
    "player_out_id" TEXT NOT NULL,
    "player_in_id" TEXT NOT NULL,
    "price_out" DOUBLE PRECISION NOT NULL,
    "price_in" DOUBLE PRECISION NOT NULL,
    "point_cost" INTEGER NOT NULL DEFAULT 0,
    "is_wildcard" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transfers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "fantasy_leagues" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "code" TEXT NOT NULL,
    "type" "LeagueType" NOT NULL DEFAULT 'PRIVATE',
    "admin_id" TEXT,
    "description" TEXT,
    "is_official" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "fantasy_leagues_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "league_members" (
    "id" TEXT NOT NULL,
    "league_id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "rank" INTEGER,
    "last_rank" INTEGER,
    "joined_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "league_members_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "chips" (
    "id" TEXT NOT NULL,
    "code" "ChipCode" NOT NULL,
    "name" TEXT NOT NULL,
    "name_ar" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "desc_ar" TEXT NOT NULL,
    "max_uses" INTEGER NOT NULL DEFAULT 1,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "rules_json" JSONB,

    CONSTRAINT "chips_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_chips" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "chip_id" TEXT NOT NULL,
    "gameweek_id" TEXT,
    "used_at" TIMESTAMP(3),
    "points_gained" INTEGER,
    "is_used" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_chips_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "rewards" (
    "id" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "title_ar" TEXT,
    "sponsor" TEXT NOT NULL,
    "sponsor_logo_url" TEXT,
    "banner_url" TEXT,
    "website_url" TEXT,
    "tier" TEXT NOT NULL DEFAULT 'GOLD',
    "description" TEXT NOT NULL,
    "gw_range" TEXT NOT NULL,
    "deadline" TIMESTAMP(3) NOT NULL,
    "status" "RewardStatus" NOT NULL DEFAULT 'ACTIVE',
    "prizes_json" JSONB NOT NULL,
    "eligibility" TEXT NOT NULL DEFAULT 'Verified Egyptian Resident (18+) · Free Entry',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "rewards_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_rewards" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "reward_id" TEXT NOT NULL,
    "is_enrolled" BOOLEAN NOT NULL DEFAULT true,
    "is_claimed" BOOLEAN NOT NULL DEFAULT false,
    "claim_code" TEXT,
    "current_rank" INTEGER,
    "claimed_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_rewards_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "notifications" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "type" "NotificationType" NOT NULL DEFAULT 'SYSTEM',
    "title" TEXT NOT NULL,
    "title_ar" TEXT,
    "body" TEXT NOT NULL,
    "body_ar" TEXT,
    "is_read" BOOLEAN NOT NULL DEFAULT false,
    "action_url" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "notifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "scoring_config" (
    "id" TEXT NOT NULL DEFAULT 'default',
    "rules_json" JSONB NOT NULL,
    "description" TEXT NOT NULL DEFAULT 'Official EFL 2026/27 Scoring Rules',
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "scoring_config_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "api_cache" (
    "key" TEXT NOT NULL,
    "payload" JSONB NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "api_cache_pkey" PRIMARY KEY ("key")
);

-- CreateTable
CREATE TABLE "countries" (
    "id" TEXT NOT NULL,
    "code" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "name_ar" TEXT NOT NULL,
    "flag_emoji" TEXT NOT NULL DEFAULT '🏳️',
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "countries_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "governorates" (
    "id" TEXT NOT NULL,
    "country_id" TEXT NOT NULL,
    "code" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "name_ar" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "governorates_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "areas" (
    "id" TEXT NOT NULL,
    "governorate_id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "name_ar" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "areas_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "regional_memberships" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "country_id" TEXT NOT NULL,
    "governorate_id" TEXT NOT NULL,
    "area_id" TEXT NOT NULL,
    "changes_count" INTEGER NOT NULL DEFAULT 0,
    "locked_until" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "regional_memberships_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "regional_competition_history" (
    "id" TEXT NOT NULL,
    "level" TEXT NOT NULL,
    "period_type" TEXT NOT NULL,
    "season" INTEGER NOT NULL DEFAULT 2026,
    "gameweek_number" INTEGER,
    "month_key" TEXT,
    "entity_id" TEXT NOT NULL,
    "entity_name" TEXT NOT NULL,
    "entity_name_ar" TEXT,
    "champion_title" TEXT NOT NULL,
    "rank" INTEGER NOT NULL,
    "total_points" INTEGER NOT NULL,
    "average_points" DOUBLE PRECISION NOT NULL,
    "member_count" INTEGER NOT NULL,
    "recorded_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "regional_competition_history_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE UNIQUE INDEX "users_username_key" ON "users"("username");

-- CreateIndex
CREATE UNIQUE INDEX "users_phone_key" ON "users"("phone");

-- CreateIndex
CREATE UNIQUE INDEX "user_profiles_user_id_key" ON "user_profiles"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "clubs_api_team_id_key" ON "clubs"("api_team_id");

-- CreateIndex
CREATE INDEX "clubs_season_idx" ON "clubs"("season");

-- CreateIndex
CREATE UNIQUE INDEX "players_api_player_id_key" ON "players"("api_player_id");

-- CreateIndex
CREATE INDEX "players_club_id_idx" ON "players"("club_id");

-- CreateIndex
CREATE INDEX "players_position_idx" ON "players"("position");

-- CreateIndex
CREATE INDEX "players_total_points_idx" ON "players"("total_points" DESC);

-- CreateIndex
CREATE INDEX "players_price_idx" ON "players"("price");

-- CreateIndex
CREATE UNIQUE INDEX "player_statistics_player_id_key" ON "player_statistics"("player_id");

-- CreateIndex
CREATE UNIQUE INDEX "gameweeks_number_key" ON "gameweeks"("number");

-- CreateIndex
CREATE INDEX "gameweeks_season_number_idx" ON "gameweeks"("season", "number");

-- CreateIndex
CREATE UNIQUE INDEX "fixtures_api_fixture_id_key" ON "fixtures"("api_fixture_id");

-- CreateIndex
CREATE INDEX "fixtures_gameweek_id_idx" ON "fixtures"("gameweek_id");

-- CreateIndex
CREATE INDEX "fixtures_status_idx" ON "fixtures"("status");

-- CreateIndex
CREATE INDEX "fixtures_kickoff_idx" ON "fixtures"("kickoff");

-- CreateIndex
CREATE UNIQUE INDEX "fantasy_teams_user_id_key" ON "fantasy_teams"("user_id");

-- CreateIndex
CREATE INDEX "fantasy_teams_total_points_idx" ON "fantasy_teams"("total_points" DESC);

-- CreateIndex
CREATE INDEX "fantasy_team_players_fantasy_team_id_idx" ON "fantasy_team_players"("fantasy_team_id");

-- CreateIndex
CREATE UNIQUE INDEX "fantasy_team_players_fantasy_team_id_player_id_key" ON "fantasy_team_players"("fantasy_team_id", "player_id");

-- CreateIndex
CREATE INDEX "gameweek_player_points_gameweek_id_idx" ON "gameweek_player_points"("gameweek_id");

-- CreateIndex
CREATE INDEX "gameweek_player_points_player_id_idx" ON "gameweek_player_points"("player_id");

-- CreateIndex
CREATE UNIQUE INDEX "gameweek_player_points_gameweek_id_player_id_key" ON "gameweek_player_points"("gameweek_id", "player_id");

-- CreateIndex
CREATE UNIQUE INDEX "fantasy_team_gameweek_scores_fantasy_team_id_gameweek_id_key" ON "fantasy_team_gameweek_scores"("fantasy_team_id", "gameweek_id");

-- CreateIndex
CREATE INDEX "transfers_fantasy_team_id_idx" ON "transfers"("fantasy_team_id");

-- CreateIndex
CREATE INDEX "transfers_gameweek_id_idx" ON "transfers"("gameweek_id");

-- CreateIndex
CREATE UNIQUE INDEX "fantasy_leagues_code_key" ON "fantasy_leagues"("code");

-- CreateIndex
CREATE INDEX "fantasy_leagues_type_idx" ON "fantasy_leagues"("type");

-- CreateIndex
CREATE INDEX "league_members_league_id_idx" ON "league_members"("league_id");

-- CreateIndex
CREATE UNIQUE INDEX "league_members_league_id_user_id_key" ON "league_members"("league_id", "user_id");

-- CreateIndex
CREATE UNIQUE INDEX "chips_code_key" ON "chips"("code");

-- CreateIndex
CREATE UNIQUE INDEX "user_chips_user_id_chip_id_key" ON "user_chips"("user_id", "chip_id");

-- CreateIndex
CREATE UNIQUE INDEX "user_rewards_user_id_reward_id_key" ON "user_rewards"("user_id", "reward_id");

-- CreateIndex
CREATE INDEX "notifications_user_id_is_read_idx" ON "notifications"("user_id", "is_read");

-- CreateIndex
CREATE INDEX "api_cache_expires_at_idx" ON "api_cache"("expires_at");

-- CreateIndex
CREATE UNIQUE INDEX "countries_code_key" ON "countries"("code");

-- CreateIndex
CREATE INDEX "governorates_country_id_idx" ON "governorates"("country_id");

-- CreateIndex
CREATE UNIQUE INDEX "governorates_country_id_code_key" ON "governorates"("country_id", "code");

-- CreateIndex
CREATE INDEX "areas_governorate_id_idx" ON "areas"("governorate_id");

-- CreateIndex
CREATE UNIQUE INDEX "areas_governorate_id_name_key" ON "areas"("governorate_id", "name");

-- CreateIndex
CREATE UNIQUE INDEX "regional_memberships_user_id_key" ON "regional_memberships"("user_id");

-- CreateIndex
CREATE INDEX "regional_memberships_country_id_idx" ON "regional_memberships"("country_id");

-- CreateIndex
CREATE INDEX "regional_memberships_governorate_id_idx" ON "regional_memberships"("governorate_id");

-- CreateIndex
CREATE INDEX "regional_memberships_area_id_idx" ON "regional_memberships"("area_id");

-- CreateIndex
CREATE INDEX "regional_competition_history_level_period_type_season_idx" ON "regional_competition_history"("level", "period_type", "season");

-- CreateIndex
CREATE INDEX "regional_competition_history_gameweek_number_idx" ON "regional_competition_history"("gameweek_number");

-- AddForeignKey
ALTER TABLE "user_profiles" ADD CONSTRAINT "user_profiles_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_profiles" ADD CONSTRAINT "user_profiles_favorite_club_id_fkey" FOREIGN KEY ("favorite_club_id") REFERENCES "clubs"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "players" ADD CONSTRAINT "players_club_id_fkey" FOREIGN KEY ("club_id") REFERENCES "clubs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "player_statistics" ADD CONSTRAINT "player_statistics_player_id_fkey" FOREIGN KEY ("player_id") REFERENCES "players"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fixtures" ADD CONSTRAINT "fixtures_gameweek_id_fkey" FOREIGN KEY ("gameweek_id") REFERENCES "gameweeks"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fixtures" ADD CONSTRAINT "fixtures_home_club_id_fkey" FOREIGN KEY ("home_club_id") REFERENCES "clubs"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fixtures" ADD CONSTRAINT "fixtures_away_club_id_fkey" FOREIGN KEY ("away_club_id") REFERENCES "clubs"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_teams" ADD CONSTRAINT "fantasy_teams_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_teams" ADD CONSTRAINT "fantasy_teams_captain_id_fkey" FOREIGN KEY ("captain_id") REFERENCES "players"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_teams" ADD CONSTRAINT "fantasy_teams_vice_captain_id_fkey" FOREIGN KEY ("vice_captain_id") REFERENCES "players"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_team_players" ADD CONSTRAINT "fantasy_team_players_fantasy_team_id_fkey" FOREIGN KEY ("fantasy_team_id") REFERENCES "fantasy_teams"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_team_players" ADD CONSTRAINT "fantasy_team_players_player_id_fkey" FOREIGN KEY ("player_id") REFERENCES "players"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "gameweek_player_points" ADD CONSTRAINT "gameweek_player_points_gameweek_id_fkey" FOREIGN KEY ("gameweek_id") REFERENCES "gameweeks"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "gameweek_player_points" ADD CONSTRAINT "gameweek_player_points_player_id_fkey" FOREIGN KEY ("player_id") REFERENCES "players"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "gameweek_player_points" ADD CONSTRAINT "gameweek_player_points_fixture_id_fkey" FOREIGN KEY ("fixture_id") REFERENCES "fixtures"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_team_gameweek_scores" ADD CONSTRAINT "fantasy_team_gameweek_scores_fantasy_team_id_fkey" FOREIGN KEY ("fantasy_team_id") REFERENCES "fantasy_teams"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_team_gameweek_scores" ADD CONSTRAINT "fantasy_team_gameweek_scores_gameweek_id_fkey" FOREIGN KEY ("gameweek_id") REFERENCES "gameweeks"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transfers" ADD CONSTRAINT "transfers_fantasy_team_id_fkey" FOREIGN KEY ("fantasy_team_id") REFERENCES "fantasy_teams"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transfers" ADD CONSTRAINT "transfers_gameweek_id_fkey" FOREIGN KEY ("gameweek_id") REFERENCES "gameweeks"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transfers" ADD CONSTRAINT "transfers_player_out_id_fkey" FOREIGN KEY ("player_out_id") REFERENCES "players"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transfers" ADD CONSTRAINT "transfers_player_in_id_fkey" FOREIGN KEY ("player_in_id") REFERENCES "players"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "fantasy_leagues" ADD CONSTRAINT "fantasy_leagues_admin_id_fkey" FOREIGN KEY ("admin_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "league_members" ADD CONSTRAINT "league_members_league_id_fkey" FOREIGN KEY ("league_id") REFERENCES "fantasy_leagues"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "league_members" ADD CONSTRAINT "league_members_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_chips" ADD CONSTRAINT "user_chips_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_chips" ADD CONSTRAINT "user_chips_chip_id_fkey" FOREIGN KEY ("chip_id") REFERENCES "chips"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_chips" ADD CONSTRAINT "user_chips_gameweek_id_fkey" FOREIGN KEY ("gameweek_id") REFERENCES "gameweeks"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_rewards" ADD CONSTRAINT "user_rewards_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_rewards" ADD CONSTRAINT "user_rewards_reward_id_fkey" FOREIGN KEY ("reward_id") REFERENCES "rewards"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "governorates" ADD CONSTRAINT "governorates_country_id_fkey" FOREIGN KEY ("country_id") REFERENCES "countries"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "areas" ADD CONSTRAINT "areas_governorate_id_fkey" FOREIGN KEY ("governorate_id") REFERENCES "governorates"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "regional_memberships" ADD CONSTRAINT "regional_memberships_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "regional_memberships" ADD CONSTRAINT "regional_memberships_country_id_fkey" FOREIGN KEY ("country_id") REFERENCES "countries"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "regional_memberships" ADD CONSTRAINT "regional_memberships_governorate_id_fkey" FOREIGN KEY ("governorate_id") REFERENCES "governorates"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "regional_memberships" ADD CONSTRAINT "regional_memberships_area_id_fkey" FOREIGN KEY ("area_id") REFERENCES "areas"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
