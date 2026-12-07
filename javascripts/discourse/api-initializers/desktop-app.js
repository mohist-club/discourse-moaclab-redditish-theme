import { apiInitializer } from "discourse/lib/api";
import DesktopAuthDialog from "../components/desktop-auth-dialog";
import DesktopChrome from "../components/desktop-chrome";
import DesktopSidebarHead from "../components/desktop-sidebar-head";
import { desktopApp, isAuthEmbed, postToApp } from "../lib/desktop-app";

// Client mode for the Moaclab desktop client (lib/desktop-app.js), design C:
// a body class the CSS keys off (scss/moaclab-desktop-app.scss: no header, the
// sidebar runs the full window height over the client's glass, the content
// stays opaque), the sidebar's head (window buttons' room, search, hide,
// wordmark, Create) and the floating capsules over the content (tabs on the
// left; update, notifications, reload and the account on the right).
//
// Log-in and sign-up open as a dialog over the app: going to /login or
// /signup opens components/desktop-auth-dialog.gjs instead, a DModal like the
// search dialog with that page in a frame. The page inside
// (body.rd-auth-embed) shows only its form and reports back by
// postMessage: its height, closed, logged in, or a social log-in.
export default apiInitializer((api) => {
  if (isAuthEmbed()) {
    authEmbed(api);
    return;
  }

  const app = desktopApp();
  if (!app) {
    return;
  }

  // the desktop layout only: a phone-sized window keeps the mobile shell
  const sync = () => {
    const desktop = !document.documentElement.classList.contains("mobile-view");
    const body = document.body.classList;
    body.toggle("rd-app", desktop);
    body.toggle(`rd-app--${app.platform}`, desktop);
  };
  sync();
  api.onPageChange(sync);

  api.renderInOutlet("above-main-container", DesktopChrome);
  api.renderInOutlet("before-sidebar-sections", DesktopSidebarHead);

  authDialog(api);
});

const AUTH_ROUTES = { login: "/login", signup: "/signup" };

function authDialog(api) {
  const router = api.container.lookup("service:router");
  const modal = api.container.lookup("service:modal");
  router.on("routeWillChange", (transition) => {
    const path = AUTH_ROUTES[transition.to?.name];
    // a cold start on /login keeps the page
    if (!path || !transition.from || api.getCurrentUser()) {
      return;
    }
    transition.abort();
    if (!document.querySelector(".rd-auth-dialog")) {
      modal.show(DesktopAuthDialog, { model: { path } });
    }
  });
}

// ---- inside the dialog's frame ----
function authEmbed(api) {
  document.body.classList.add("rd-auth-embed");
  document.documentElement.classList.add("rd-auth-embed");

  // logged in (the page reloads or redirects after a successful log-in)
  if (api.getCurrentUser()) {
    postToApp("logged-in");
    return;
  }

  // the dialog sizes its card to the form
  let last = 0;
  const report = () => {
    const form = document.querySelector(".login-fullpage, .signup-fullpage");
    const height = form
      ? form.getBoundingClientRect().height
      : document.documentElement.scrollHeight;
    if (height && Math.abs(height - last) >= 1) {
      last = height;
      postToApp("size", { height });
    }
  };
  new ResizeObserver(report).observe(document.body);
  new MutationObserver(report).observe(document.body, {
    childList: true,
    subtree: true,
  });
  report();

  // a log-in that completes without a reload (e.g. a second factor step)
  api.onPageChange(() => {
    if (api.getCurrentUser()) {
      postToApp("logged-in");
    }
  });

  const providers = (api.container.lookup("service:site")?.auth_providers || [])
    .map((p) => p.name)
    .filter(Boolean);
  document.addEventListener(
    "click",
    (event) => {
      const button = event.target.closest?.(
        ".btn-social, .login-buttons button, [data-name]"
      );
      if (!button) {
        return;
      }
      const name =
        button.dataset.name ||
        [...button.classList].find((c) => providers.includes(c));
      if (name && providers.includes(name)) {
        event.preventDefault();
        event.stopImmediatePropagation();
        postToApp("external", { name });
      }
    },
    true
  );
}
