import { apiInitializer } from "discourse/lib/api";

const HEX = /^#?([0-9a-f]{3}|[0-9a-f]{6})$/i;

export default apiInitializer(() => {
  if (!settings.header_wordmark) {
    return;
  }

  const root = document.documentElement;
  root.classList.add("moaclab-wordmark");

  const match = String(settings.header_wordmark_color || "")
    .trim()
    .match(HEX);
  if (match) {
    root.style.setProperty("--moaclab-wordmark-color", `#${match[1]}`);
  }
});
