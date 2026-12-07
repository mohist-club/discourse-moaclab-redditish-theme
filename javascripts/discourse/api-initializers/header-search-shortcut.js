import { apiInitializer } from "discourse/lib/api";

const SEARCH_INPUT = ".d-header #header-search-input";

// ⌘K / Ctrl K focuses the header search; "/" is already handled by core.
export default apiInitializer((api) => {
  if (!settings.header_search_shortcut) {
    return;
  }

  const siteSettings = api.container.lookup("service:site-settings");
  const root = document.documentElement;
  const isApple = /Mac|iPhone|iPad|iPod/i.test(
    navigator.userAgentData?.platform || navigator.platform || ""
  );
  // Chat uses ⌘K / Ctrl K for its channel switcher, so fall back to "/".
  const modK = !siteSettings.chat_enabled;
  const hint = modK ? (isApple ? "⌘ K" : "Ctrl K") : "/";

  root.classList.add("moaclab-search-shortcut");
  root.style.setProperty("--moaclab-search-shortcut", JSON.stringify(hint));

  if (!modK || root.dataset.moaclabSearchShortcut) {
    return;
  }
  root.dataset.moaclabSearchShortcut = "1";

  document.addEventListener("keydown", (event) => {
    if (
      event.key?.toLowerCase() !== "k" ||
      event.altKey ||
      event.shiftKey ||
      !(isApple ? event.metaKey && !event.ctrlKey : event.ctrlKey)
    ) {
      return;
    }

    const input = document.querySelector(SEARCH_INPUT);
    if (!input || input.offsetParent === null) {
      return;
    }

    // Leave ⌘K / Ctrl K to editors (the composer uses it to insert a link).
    const target = event.target;
    if (
      target !== input &&
      target instanceof HTMLElement &&
      (target.isContentEditable ||
        target.closest("textarea, input, select, [contenteditable]"))
    ) {
      return;
    }

    event.preventDefault();
    input.focus();
    input.select();
  });
});
