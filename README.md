# EFL – Egyptian Fantasy League

Complete full-stack mobile application for the **Egyptian Fantasy League (EFL)** built from the 23 EFL mobile design references in `FPL/`.

## Architecture

```text
EFL/
├── FPL/                    # 23 uploaded UI/UX design references
├── backend/                # Node.js + Express + Prisma + PostgreSQL REST API
│   ├── docker-compose.yml  # Local PostgreSQL 16 service
│   ├── .env.example        # Environment variables template (keep APISPORTS_API_KEY secret!)
│   ├── prisma/
│   │   ├── schema.prisma   # 18 relational models (Users, Clubs, Players, Fantasy, Leagues, Chips, Rewards)
│   │   └── seed.js         # Seeds scoring rules, chips, official league, rewards, demo dev user
│   ├── src/
│   │   ├── config/         # Environment & Prisma client
│   │   ├── middleware/     # JWT auth, role guard, Zod/Prisma error handling
│   │   ├── services/
│   │   │   ├── apiFootball.js   # API-Football V3 client (caching, rate throttle, pagination)
│   │   │   └── scoringEngine.js # Independent configurable Fantasy scoring & validation engine
│   │   ├── routes/         # Modular REST API routers
│   │   ├── scripts/
│   │   │   └── syncFootball.js  # CLI sync for Egyptian Premier League (league=233, season=2026)
│   │   ├── app.js
│   │   └── server.js
│   └── tests/
│       └── scoringEngine.test.js # Node built-in unit tests (8/8 passing)
└── mobile/                 # Flutter + Dart + Riverpod + Dio + GoRouter (Material 3)
    ├── pubspec.yaml
    └── lib/
        ├── core/           # Brand colors, Light/Dark themes, EN/AR RTL strings, Dio client, GoRouter
        ├── providers/      # Riverpod app settings & auth state
        ├── shared/widgets/ # EflAppBar, EflShell, FootballPitch, ClubBadge, EflSegmentedTabs
        └── features/       # All 20+ screens matching the EFL reference designs
```

## Quick Start

### 1. Backend (PostgreSQL + Express + Prisma)

```bash
cd backend
cp .env.example .env
# Edit .env and set your real APISPORTS_API_KEY and JWT_SECRET

docker compose up -d
npm install
npm run prisma:generate
npm run prisma:migrate
npm run prisma:seed

# Sync live Egyptian Premier League data (League 233, Season 2026) from API-Football V3
npm run sync:football

# Start API server (http://localhost:4000)
npm run dev
```

### 2. Backend Unit Tests

```bash
cd backend
npm test
```

### 3. Flutter Mobile App

```bash
cd mobile
flutter create . --org eg.efl --project-name efl_mobile   # generates platform android/ & ios/ folders once
flutter pub get
flutter analyze
flutter run
```

To point the mobile app at a custom backend URL:

```bash
flutter run --dart-define=API_BASE_URL=https://api.your-domain.com/api/v1
```

## Backend REST API Endpoints (`/api/v1`)

| Module | Method & Path | Description |
| --- | --- | --- |
| Health | `GET /health` | Service health check |
| Auth | `POST /auth/register`, `POST /auth/login`, `POST /auth/verify-otp`, `GET /auth/me` | JWT authentication & OTP |
| Users | `GET /users/profile`, `PATCH /users/profile` | Profile, language, dark mode, visibility |
| Football | `GET /football/clubs`, `GET /football/standings` | Egyptian Premier League clubs & table |
| Players | `GET /football/players`, `GET /football/players/:id`, `GET /football/players/compare` | Search, filter, profile & comparison |
| Fixtures | `GET /football/gameweeks`, `GET /football/gameweeks/current`, `GET /football/fixtures`, `GET /football/fixtures/:id` | Gameweeks & match details |
| Sync | `GET /football/sync/status`, `POST /football/sync/trigger` | API-Football V3 sync status & admin trigger |
| Fantasy | `GET /fantasy/team`, `POST /fantasy/team`, `PUT /fantasy/team/lineup`, `POST /fantasy/team/auto-pick` | Squad creation, lineup, formation, captain |
| Transfers | `POST /fantasy/transfers`, `GET /fantasy/transfers/history` | Validated transfers & history |
| Points | `GET /fantasy/points` | Live/provisional & confirmed breakdown |
| Chips | `GET /fantasy/chips`, `POST /fantasy/chips/activate` | Wildcard, Free Hit, Triple Captain, Bench Boost |
| Leagues | `GET /leagues`, `POST /leagues`, `POST /leagues/join`, `GET /leagues/:id` | Private, Global & H2H leagues |
| Rewards | `GET /rewards`, `GET /rewards/:id`, `POST /rewards/:id/claim` | Sponsored competitions & reward claiming |
| Notifications | `GET /notifications`, `PATCH /notifications/:id/read`, `POST /notifications/read-all` | User alerts & unread management |
| Rules | `GET /rules` | Configurable scoring engine rules |

## Security Note

- `APISPORTS_API_KEY` is stored **strictly** in `backend/.env` and never bundled in Flutter client code.
- All API-Football requests pass through the backend with database-backed caching (`ApiCache`) and rate-limit throttling.
