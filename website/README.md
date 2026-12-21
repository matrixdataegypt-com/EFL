# EFL Official Website

Marketing and Android-download website for Egyptian Fantasy League.

## Local development

```bash
cd website
npm install
npm run dev
```

## Production build

```bash
npm run build
```

## Android APK download

Set `NEXT_PUBLIC_APK_URL` to the public, direct-download URL of the signed Android APK before deployment.

Example:

```env
NEXT_PUBLIC_APK_URL=https://your-domain.com/downloads/efl.apk
```

If this variable is not set, download calls remain on the download section and the page clearly shows that the APK link is coming soon. Do not publish an unverified or private storage URL.

## Vercel

Create a Vercel project connected to this repository and set **Root Directory** to `website`. Framework preset: Next.js. Add `NEXT_PUBLIC_APK_URL` in Project Environment Variables when the public APK URL is ready.
