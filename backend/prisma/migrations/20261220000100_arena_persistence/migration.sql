-- EFL Arena persistent multiplayer storage
-- Review and apply manually after confirming the production schema and backup.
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
