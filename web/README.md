# EFL Web — Production React Application

Public companion website for the Egyptian Fantasy League. The Flutter application remains the primary place for team management and gameplay.

## Stack
- React 19 + Vite
- Responsive CSS
- Existing EFL Express API + PostgreSQL

## Local development
1. Install Node.js 20 or newer.
2. From this directory run:

```bash
npm install
cp .env.example .env
npm run dev
```

3. `VITE_API_URL` defaults to the current EFL Railway production API origin. Override it for another environment, without a trailing slash or `/api/v1` suffix.

## Production build
```bash
npm ci
npm run build
npm run preview
```

The production output is generated in `dist/`.

## API
The website consumes these public read-only endpoints:
- `GET /api/v1/public/fantasy`
- `GET /api/v1/public/fantasy?gameweek=1`
- `GET /api/v1/public/clubs`
- `GET /api/v1/public/fixtures?limit=50`
- `GET /api/v1/public/arena`
- `GET /api/v1/public/gameweeks`

Only confirmed Fantasy teams and profiles with `publicVisibility=true` are included in public user rankings. The public endpoints do not return emails, phone numbers, credentials, private squad data, or internal profile records.

## Deploy to Vercel
- Import the EFL repository and select the `feature/web-rankings-match-center` branch for preview, or deploy the merged production branch.
- Set Root Directory to `web`.
- Framework Preset: Vite.
- Build Command: `npm run build`.
- Output Directory: `dist`.
- Add `VITE_API_URL` with the public backend origin.
- Configure backend `CORS_ORIGIN` to include the deployed website origin (comma-separated origins if needed).

## Important
Fantasy total points, Egyptian club standings, and Arena XP are three distinct leaderboards. Do not merge their scoring systems. Public profile visibility is respected by the API.
