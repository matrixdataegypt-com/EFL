import type { MetadataRoute } from "next";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Egyptian Fantasy League",
    short_name: "EFL",
    description: "كوّن فريقك، نافس أصحابك، وعِش الدوري المصري بطريقة جديدة.",
    start_url: "/",
    display: "standalone",
    background_color: "#F4F5F7",
    theme_color: "#172B45",
    lang: "ar",
    dir: "rtl",
  };
}
