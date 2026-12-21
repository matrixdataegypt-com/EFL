"use client";

import { useState } from "react";

const apkUrl = process.env.NEXT_PUBLIC_APK_URL || "";
const copy = {
  ar: {
    nav: ["عن EFL", "طريقة اللعب", "المميزات", "الأسئلة الشائعة"],
    download: "حمّل التطبيق",
    eyebrow: "الدوري المصري.. بطريقتك",
    title: "إحنا الدوري،",
    title2: "إحنا الحكاية.",
    lead: "اختار لاعيبتك، ابنِ فريقك، ونافس صحابك على القمة. الدوري المصري دلوقتي في إيدك.",
    primary: "حمّل EFL للأندرويد",
    secondary: "اكتشف طريقة اللعب",
    note: "متاح لأجهزة Android • نسخة APK",
    badge: "موسم 2026 / 2027",
    sectionEyebrow: "مش مجرد فانتازي",
    sectionTitle: "كل جولة.. حكاية جديدة.",
    sectionLead: "عِش تفاصيل الدوري المصري، وخلي قراراتك الكروية هي اللي تتكلم.",
    features: [
      ["01", "كوّن فريقك", "اختار تشكيلتك من نجوم الدوري ووازن ميزانيتك عشان تبني فريق ينافس."],
      ["02", "نافس أصحابك", "ادخل دوريات خاصة، العب Head-to-Head، واثبت مين فاهم الكورة أكتر."],
      ["03", "اجمع XP وارتقِ", "كل مواجهة فرصة تكسب خبرة، تطلع مستويات، وتثبت مكانك بين الأفضل."],
    ],
    stepsEyebrow: "ابدأ المنافسة",
    stepsTitle: "ثلاث خطوات.. وتبقى في اللعبة.",
    steps: [["01", "حمّل التطبيق", "نزّل نسخة EFL على موبايل Android."], ["02", "اعمل فريقك", "اختار لاعيبتك وظبّط تشكيلتك قبل الجولة."], ["03", "نافس على القمة", "تابع نقاطك وتحدى أصحابك كل Gameweek."]],
    ctaTitle: "مستعد تثبت إنك الكوتش الأفضل؟",
    ctaLead: "مكانك في المنافسة مستنيك. ابدأ رحلتك مع EFL.",
    faqTitle: "عندك سؤال؟",
    faqs: [["هل EFL مجانية؟", "تقدر تبدأ تجربتك وتنشئ فريقك داخل التطبيق. أي مسابقات أو مكافآت إضافية بتكون موضحة بشروطها."], ["هل التطبيق متاح على iPhone؟", "الموقع مخصص حاليًا لتحميل نسخة Android APK. هنعلن عن إصدار iOS عند توفره."], ["إزاي ألعب مع أصحابي؟", "من داخل التطبيق تقدر تنضم لدوريات وتنافس أصحابك، حسب الخصائص المتاحة في حسابك."], ["هل أقدر أغيّر فريقي؟", "تقدر تدير تشكيلتك وانتقالاتك وفق قواعد اللعبة ومواعيد كل جولة."]],
    footer: "كل الحقوق محفوظة لـ Egyptian Fantasy League.",
    soon: "رابط تحميل APK هيتضاف قريبًا",
  },
  en: {
    nav: ["About EFL", "How to play", "Features", "FAQ"],
    download: "Get the app",
    eyebrow: "The Egyptian league. Your way.",
    title: "We are the league,",
    title2: "we are the story.",
    lead: "Pick your players, build your squad, and challenge your friends. The Egyptian league is now in your hands.",
    primary: "Download EFL for Android",
    secondary: "Discover how to play",
    note: "For Android devices • APK release",
    badge: "2026 / 2027 Season",
    sectionEyebrow: "More than fantasy",
    sectionTitle: "Every gameweek tells a story.",
    sectionLead: "Live every moment of Egyptian football. Let your decisions do the talking.",
    features: [["01", "Build your squad", "Pick stars from the league and balance your budget to create a winning team."], ["02", "Challenge your friends", "Join private leagues, play Head-to-Head, and prove your football knowledge."], ["03", "Earn XP and level up", "Every matchup is a chance to gain experience, rise through levels, and stand out."]],
    stepsEyebrow: "Join the competition",
    stepsTitle: "Three steps. You're in.",
    steps: [["01", "Get the app", "Download EFL on your Android phone."], ["02", "Build your team", "Pick your players and set your lineup before the gameweek."], ["03", "Compete for the top", "Track your points and challenge your friends every gameweek."]],
    ctaTitle: "Ready to prove you're the best manager?",
    ctaLead: "Your place in the competition is waiting. Start your EFL journey.",
    faqTitle: "Frequently asked questions",
    faqs: [["Is EFL free to play?", "You can get started and create your team in the app. Any additional competitions or rewards are subject to their published terms."], ["Is EFL available on iPhone?", "This website currently provides the Android APK. We'll announce an iOS release when available."], ["How can I play with friends?", "Join leagues and compete with friends inside the app, subject to the features available on your account."], ["Can I change my team?", "Manage your lineup and transfers according to the game rules and each gameweek deadline."]],
    footer: "All rights reserved to Egyptian Fantasy League.",
    soon: "APK download link coming soon",
  },
};

function Arrow({ rtl = true }: { rtl?: boolean }) {
  return <span aria-hidden="true">{rtl ? "←" : "→"}</span>;
}

export default function Home() {
  const [lang, setLang] = useState<"ar" | "en">("ar");
  const t = copy[lang];
  const rtl = lang === "ar";
  const download = apkUrl ? apkUrl : "#download";
  const direction = rtl ? "rtl" : "ltr";

  return (
    <main dir={direction} className={rtl ? "site rtl" : "site ltr"}>
      <div className="topline"><span className="live-dot" /> {t.badge} <span className="topline-separator">/</span> EGYPTIAN FANTASY LEAGUE</div>
      <header className="header shell">
        <a className="brand" href="#" aria-label="EFL home">
          <span className="brand-mark"><b>E</b><b>F</b><b>L</b></span>
          <span className="brand-name">EGYPTIAN <strong>FANTASY LEAGUE</strong></span>
        </a>
        <nav className="nav">
          {t.nav.map((item, i) => <a key={item} href={["#about", "#how-to-play", "#features", "#faq"][i]}>{item}</a>)}
        </nav>
        <details className="mobile-nav">
          <summary aria-label={rtl ? "فتح القائمة" : "Open navigation"}>☰</summary>
          <nav aria-label={rtl ? "القائمة الرئيسية" : "Main navigation"}>
            {t.nav.map((item, i) => <a key={item} href={["#about", "#how-to-play", "#features", "#faq"][i]}>{item}</a>)}
          </nav>
        </details>
        <div className="header-actions">
          <button className="language" onClick={() => setLang(rtl ? "en" : "ar")} aria-label="Change language">{rtl ? "EN" : "عربي"}</button>
          <a className="button button-small" href={download} download={apkUrl ? "EFL.apk" : undefined}>{t.download} <Arrow rtl={rtl} /></a>
        </div>
      </header>

      <section className="hero shell" id="about">
        <div className="hero-copy">
          <div className="eyebrow"><span /> {t.eyebrow}</div>
          <h1>{t.title}<br /><em>{t.title2}</em></h1>
          <p className="hero-lead">{t.lead}</p>
          <div className="hero-actions">
            <a className="button button-primary" href={download} download={apkUrl ? "EFL.apk" : undefined}>{t.primary} <Arrow rtl={rtl} /></a>
            <a className="button button-ghost" href="#how-to-play">{t.secondary}</a>
          </div>
          <p className="download-note"><span className="android-icon">●</span> {apkUrl ? t.note : t.soon}</p>
          <div className="hero-proof"><span className="proof-line" /> <span>FOOTBALL IS OUR LANGUAGE</span> <span className="proof-line" /></div>
        </div>
        <div className="hero-art" aria-label="EFL football visual">
          <div className="art-glow" />
          <div className="orbit orbit-one" /><div className="orbit orbit-two" />
          <div className="season-stamp"><small>OFFICIAL</small><strong>EFL</strong><small>2026 — 27</small></div>
          <div className="hero-ball"><div className="ball-shine" /><div className="ball-panel p1" /><div className="ball-panel p2" /><div className="ball-panel p3" /></div>
          <div className="art-caption"><span>01 / 03</span><span>THE GAME IS YOURS</span></div>
          <div className="vertical-word">EGYPTIAN FOOTBALL CULTURE</div>
        </div>
        <div className="hero-bottom"><span>01</span><span className="bottom-rule" /><span>SCROLL TO EXPLORE</span><span className="bottom-year">EST. FOR THE FANS</span></div>
      </section>

      <section className="intro section shell" id="features">
        <div className="section-kicker"><span>01</span><span>{t.sectionEyebrow}</span></div>
        <div className="intro-heading"><h2>{t.sectionTitle}</h2><p>{t.sectionLead}</p></div>
        <div className="feature-grid">
          {t.features.map(([number, title, body], i) => <article className="feature-card" key={number}>
            <div className="feature-top"><span>{number}</span><span className="feature-symbol">{["✳", "↗", "✦"][i]}</span></div>
            <h3>{title}</h3><p>{body}</p><div className="card-line" />
          </article>)}
        </div>
      </section>

      <section className="how-section" id="how-to-play">
        <div className="shell how-inner">
          <div className="section-kicker light"><span>02</span><span>{t.stepsEyebrow}</span></div>
          <h2>{t.stepsTitle}</h2>
          <div className="steps-grid">{t.steps.map(([number, title, body]) => <article className="step" key={number}><span className="step-number">{number}</span><div><h3>{title}</h3><p>{body}</p></div><span className="step-arrow">↗</span></article>)}</div>
        </div>
      </section>

      <section className="cta shell" id="download">
        <div className="cta-orbit" />
        <div className="cta-copy"><div className="eyebrow"><span /> EFL — YOUR GAME, YOUR GLORY</div><h2>{t.ctaTitle}</h2><p>{t.ctaLead}</p></div>
        <a className="button button-primary cta-button" href={download} download={apkUrl ? "EFL.apk" : undefined}>{t.primary} <Arrow rtl={rtl} /></a>
      </section>

      <section className="faq shell" id="faq">
        <div className="section-kicker"><span>03</span><span>FAQ</span></div>
        <h2>{t.faqTitle}</h2>
        <div className="faq-list">{t.faqs.map(([q, a], i) => <details key={q} className="faq-item"><summary><span className="faq-index">0{i + 1}</span>{q}<span className="faq-plus">+</span></summary><p>{a}</p></details>)}</div>
      </section>

      <footer className="footer">
        <div className="shell footer-inner">
          <a className="brand footer-brand" href="#"><span className="brand-mark"><b>E</b><b>F</b><b>L</b></span><span className="brand-name">EGYPTIAN <strong>FANTASY LEAGUE</strong></span></a>
          <span className="footer-tagline">إحنا الدوري.. إحنا الحكاية</span>
          <span className="copyright">© {new Date().getFullYear()} {t.footer}</span>
        </div>
      </footer>
    </main>
  );
}
