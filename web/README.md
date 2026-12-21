# EFL Web — React + Vite

Responsive companion website for EFL. The Flutter mobile app remains the primary product for team management and gameplay.

## Stack
- React 19
- Vite
- Plain CSS (existing EFL visual system)

## Run locally
```bash
cd web
npm install
npm run dev
```

Create a production build:
```bash
npm run build
npm run preview
```

## Current status
This branch contains the React/Vite UI foundation for Overview, Fantasy Rankings, Match Center, Arena Rankings, and Ranks & XP. Ranking values are deliberately not fabricated. The API integration is still pending.

## API integration
Verify existing EFL API response contracts before wiring live data. Keep Fantasy Points, Egyptian league club standings, and Arena XP as separate ranking systems. The mobile app and existing backend remain unchanged.
