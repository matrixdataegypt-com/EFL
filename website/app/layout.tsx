import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "EFL — إحنا الدوري، إحنا الحكاية",
  description: "كوّن فريقك، نافس أصحابك، وعِش الدوري المصري بطريقة جديدة مع Egyptian Fantasy League.",
  applicationName: "Egyptian Fantasy League",
  openGraph: {
    title: "EFL — إحنا الدوري، إحنا الحكاية",
    description: "الدوري المصري بقى لعبتك. حمّل EFL وابدأ المنافسة.",
    type: "website",
  },
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="ar" dir="rtl"><body>{children}</body></html>;
}
