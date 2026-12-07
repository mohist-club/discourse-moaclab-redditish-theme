import { apiInitializer } from "discourse/lib/api";
import I18n, { i18n } from "discourse-i18n";

export default apiInitializer((api) => {
  if (!settings.header_search_brand_mark) {
    return;
  }

  const siteSettings = api.container.lookup("service:site-settings");
  const root = document.documentElement;
  const logo = siteSettings.site_logo_small_url;

  root.classList.add("moaclab-search-mark");
  if (logo) {
    root.style.setProperty(
      "--moaclab-search-mark",
      `url(${JSON.stringify(logo)})`
    );
  } else {
    const initial = Array.from((siteSettings.title || "M").trim())[0] || "M";
    root.classList.add("moaclab-search-mark-text");
    root.style.setProperty(
      "--moaclab-search-initial",
      JSON.stringify(initial.toLowerCase())
    );
  }

  // Header search placeholder, e.g. 「搜索 Moaclab」.
  const search = I18n.translations?.[I18n.currentLocale()]?.js?.search;
  if (search) {
    search.title = i18n(themePrefix("header_search_placeholder"));
  }
});
