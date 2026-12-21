# EFL Official Website

Marketing and Android-download website for Egyptian Fantasy League.

## Local development

```bash
cd website
npm install
npm run dev
```

## Checks and production build

```bash
npm run lint
npm run build
```

## Environment variables

Copy `.env.example` to `.env.local` and set:

- `NEXT_PUBLIC_SITE_URL`: the canonical public website origin, without a trailing slash. This enables the sitemap URL in `robots.txt` and populates `sitemap.xml`.
- `NEXT_PUBLIC_APK_URL`: a direct, publicly accessible URL to the signed Android APK. Do not use a private storage URL or a temporary sandbox link.

If the APK URL is not set, the website shows that the download link is coming soon rather than presenting a broken download.

## Vercel deployment

Import the GitHub repository `matrixdataegypt-com/EFL` into Vercel, select the `website-launch` branch, set **Root Directory** to `website`, and use the Next.js framework preset. Add the environment variables above in the Vercel project settings, then deploy.

The GitHub repository must first be authorized in Vercel through the GitHub integration. The project has not been deployed yet.
