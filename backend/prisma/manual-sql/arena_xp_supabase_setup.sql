-- EFL Arena + XP runtime prerequisites
-- Safe to run in Supabase SQL Editor: creates only missing XP tables/indexes.
-- Does not delete, truncate, or modify existing user/game data.
-- Review the existing schema and take a backup before production changes.

CREATE TABLE IF NOT EXISTS xp_levels (
  id TEXT PRIMARY KEY,
  level INTEGER NOT NULL UNIQUE,
  name TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  min_xp INTEGER NOT NULL,
  badge_color TEXT NOT NULL DEFAULT '#D6A63C',
  badge_icon TEXT NOT NULL DEFAULT 'star',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS xp_h2h_config (
  id TEXT PRIMARY KEY DEFAULT 'default',
  rules_json JSONB NOT NULL,
  active_season_number INTEGER NOT NULL DEFAULT 2026,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS h2h_seasons (
  id TEXT PRIMARY KEY,
  season_number INTEGER NOT NULL UNIQUE,
  name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'ACTIVE',
  champion_user_id TEXT,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  ended_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS user_xp_profiles (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL UNIQUE,
  lifetime_xp INTEGER NOT NULL DEFAULT 0,
  season_xp INTEGER NOT NULL DEFAULT 0,
  current_level INTEGER NOT NULL DEFAULT 1,
  current_streak INTEGER NOT NULL DEFAULT 0,
  best_streak INTEGER NOT NULL DEFAULT 0,
  total_h2h_wins INTEGER NOT NULL DEFAULT 0,
  total_h2h_draws INTEGER NOT NULL DEFAULT 0,
  total_h2h_losses INTEGER NOT NULL DEFAULT 0,
  season_number INTEGER NOT NULL DEFAULT 2026,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS user_xp_profiles_lifetime_xp_idx ON user_xp_profiles(lifetime_xp DESC);
CREATE INDEX IF NOT EXISTS user_xp_profiles_season_xp_idx ON user_xp_profiles(season_xp DESC);

CREATE TABLE IF NOT EXISTS xp_transactions (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  amount INTEGER NOT NULL,
  type TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'LIFETIME_AND_SEASON',
  season_number INTEGER NOT NULL DEFAULT 2026,
  reference_type TEXT,
  reference_id TEXT,
  idempotency_key TEXT NOT NULL UNIQUE,
  description TEXT NOT NULL,
  admin_id TEXT,
  reason TEXT,
  reversed_tx_id TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS xp_transactions_user_created_idx ON xp_transactions(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS xp_transactions_season_idx ON xp_transactions(season_number);

CREATE TABLE IF NOT EXISTS user_achievements (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  code TEXT NOT NULL,
  season_number INTEGER NOT NULL DEFAULT 0,
  xp_awarded INTEGER NOT NULL,
  match_id TEXT,
  unlocked_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT user_achievements_user_code_season_key UNIQUE(user_id, code, season_number)
);
CREATE INDEX IF NOT EXISTS user_achievements_user_idx ON user_achievements(user_id);

-- Arena tables (same column names and relations as schema.postgres.prisma)
CREATE TABLE IF NOT EXISTS arena_questions (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  category TEXT NOT NULL,
  category_ar TEXT NOT NULL,
  question TEXT NOT NULL,
  question_ar TEXT NOT NULL,
  options JSONB NOT NULL,
  correct_index INTEGER NOT NULL CHECK (correct_index BETWEEN 0 AND 3),
  difficulty TEXT NOT NULL DEFAULT 'MEDIUM',
  language TEXT NOT NULL DEFAULT 'BILINGUAL',
  explanation TEXT,
  source TEXT,
  version INTEGER NOT NULL DEFAULT 1,
  status TEXT NOT NULL DEFAULT 'DRAFT',
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS arena_questions_status_category_difficulty_idx
  ON arena_questions(status, category, difficulty);

CREATE TABLE IF NOT EXISTS arena_matches (
  id TEXT PRIMARY KEY,
  code TEXT UNIQUE,
  mode TEXT NOT NULL DEFAULT 'QUICK',
  status TEXT NOT NULL DEFAULT 'WAITING',
  host_user_id TEXT NOT NULL,
  max_players INTEGER NOT NULL DEFAULT 4 CHECK (max_players BETWEEN 2 AND 4),
  question_count INTEGER NOT NULL DEFAULT 10 CHECK (question_count = 10),
  settings_json JSONB,
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS arena_matches_status_created_idx ON arena_matches(status, created_at);
CREATE INDEX IF NOT EXISTS arena_matches_host_created_idx ON arena_matches(host_user_id, created_at);

CREATE TABLE IF NOT EXISTS arena_participants (
  id TEXT PRIMARY KEY,
  match_id TEXT NOT NULL REFERENCES arena_matches(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'JOINED',
  score INTEGER NOT NULL DEFAULT 0,
  correct_count INTEGER NOT NULL DEFAULT 0,
  total_answer_ms INTEGER NOT NULL DEFAULT 0,
  xp_awarded INTEGER NOT NULL DEFAULT 0,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  finished_at TIMESTAMPTZ,
  CONSTRAINT arena_participants_match_user_key UNIQUE(match_id, user_id)
);
CREATE INDEX IF NOT EXISTS arena_participants_match_score_idx ON arena_participants(match_id, score DESC, total_answer_ms);
CREATE INDEX IF NOT EXISTS arena_participants_user_joined_idx ON arena_participants(user_id, joined_at DESC);

CREATE TABLE IF NOT EXISTS arena_match_questions (
  id TEXT PRIMARY KEY,
  match_id TEXT NOT NULL REFERENCES arena_matches(id) ON DELETE CASCADE,
  question_id TEXT NOT NULL REFERENCES arena_questions(id),
  position INTEGER NOT NULL,
  question_version INTEGER NOT NULL DEFAULT 1,
  category TEXT NOT NULL,
  category_ar TEXT NOT NULL,
  question TEXT NOT NULL,
  question_ar TEXT NOT NULL,
  options JSONB NOT NULL,
  correct_index INTEGER NOT NULL CHECK (correct_index BETWEEN 0 AND 3),
  difficulty TEXT NOT NULL,
  max_points INTEGER NOT NULL DEFAULT 100,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT arena_match_questions_position_key UNIQUE(match_id, position),
  CONSTRAINT arena_match_questions_question_key UNIQUE(match_id, question_id)
);

CREATE TABLE IF NOT EXISTS arena_answers (
  id TEXT PRIMARY KEY,
  match_id TEXT NOT NULL REFERENCES arena_matches(id) ON DELETE CASCADE,
  participant_id TEXT NOT NULL REFERENCES arena_participants(id) ON DELETE CASCADE,
  question_id TEXT NOT NULL REFERENCES arena_match_questions(id) ON DELETE CASCADE,
  selected_index INTEGER NOT NULL CHECK (selected_index BETWEEN 0 AND 3),
  is_correct BOOLEAN NOT NULL DEFAULT FALSE,
  points_earned INTEGER NOT NULL DEFAULT 0,
  answer_time_ms INTEGER NOT NULL DEFAULT 0 CHECK (answer_time_ms >= 0),
  answered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT arena_answers_participant_question_key UNIQUE(participant_id, question_id)
);
CREATE INDEX IF NOT EXISTS arena_answers_match_answered_idx ON arena_answers(match_id, answered_at);

CREATE TABLE IF NOT EXISTS arena_reward_jobs (
  id TEXT PRIMARY KEY,
  match_id TEXT NOT NULL REFERENCES arena_matches(id) ON DELETE CASCADE,
  participant_id TEXT NOT NULL REFERENCES arena_participants(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL,
  idempotency_key TEXT NOT NULL UNIQUE,
  xp_amount INTEGER NOT NULL CHECK (xp_amount >= 0),
  status TEXT NOT NULL DEFAULT 'PENDING',
  attempts INTEGER NOT NULL DEFAULT 0,
  last_error TEXT,
  processed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT arena_reward_jobs_match_participant_key UNIQUE(match_id, participant_id)
);
CREATE INDEX IF NOT EXISTS arena_reward_jobs_status_created_idx ON arena_reward_jobs(status, created_at);

-- Verification: all required runtime tables should be listed.
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
    'xp_levels','xp_h2h_config','h2h_seasons','user_xp_profiles',
    'xp_transactions','user_achievements','arena_questions',
    'arena_matches','arena_participants','arena_match_questions',
    'arena_answers','arena_reward_jobs'
  )
ORDER BY table_name;
