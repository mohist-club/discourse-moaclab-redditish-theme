import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import UserMenuWrapper from "discourse/components/header/user-menu-wrapper";
import bodyClass from "discourse/helpers/body-class";
import getURL from "discourse/lib/get-url";
import DiscourseURL from "discourse/lib/url";
import { i18n } from "discourse-i18n";
import { desktopApp } from "../lib/desktop-app";
import DesktopSearchModal from "./desktop-search-modal";

const COLLAPSED_KEY = "moaclab-desktop-sidebar-collapsed";
const TABS_KEY = "moaclab-desktop-tabs";
const MAX_TABS = 12;

function readStorage(key) {
  try {
    return window.localStorage.getItem(key);
  } catch {
    return null;
  }
}

function writeStorage(key, value) {
  try {
    window.localStorage.setItem(key, value);
  } catch {
    // private window or blocked storage: lasts until reload
  }
}

// "(3) 帖子标题 - Moaclab" → "帖子标题"
function pageTitleText() {
  const site = (
    document.querySelector("meta[property='og:site_name']")?.content || ""
  ).trim();
  let title = (document.title || "").replace(/^\(\d+\)\s*/, "").trim();
  if (site && title.endsWith(` - ${site}`)) {
    title = title.slice(0, -(site.length + 3)).trim();
  }
  return title;
}

// /t/slug/123/4 → 123
function topicIdOf(url) {
  const m = /^\/t\/(?:[^/?#]+\/)?(\d+)(?:[/?#]|$)/.exec(url || "");
  return m ? m[1] : null;
}

// Pages that open in a tab of their own: a topic, or the CAD viewer showing
// one model (/viewer?id= / upload= / url=, or a local file with
// mode=preview). The drawings list (/viewer) stays in the main tab.
function tabKeyOf(url) {
  const topic = topicIdOf(url);
  if (topic) {
    return `topic:${topic}`;
  }
  let parsed;
  try {
    parsed = new URL(url || "", window.location.origin);
  } catch {
    return null;
  }
  const params = parsed.searchParams;
  if (parsed.pathname !== "/viewer" || params.get("embed") === "1") {
    return null;
  }
  for (const key of ["id", "upload", "url"]) {
    if (params.get(key)) {
      return `viewer:${key}:${params.get(key)}`;
    }
  }
  return params.get("mode") === "preview" ? "viewer:preview" : null;
}

function readTabs() {
  try {
    const data = JSON.parse(readStorage(TABS_KEY) || "null");
    if (Array.isArray(data?.tabs) && data.tabs.length) {
      return data.tabs
        .filter((tab) => tab && typeof tab.url === "string")
        .map((tab) => ({
          id: String(tab.id || ""),
          url: tab.url,
          title: String(tab.title || ""),
        }));
    }
  } catch {
    // ignore a broken entry
  }
  return null;
}

let nextId = 1;
function newTab(url, title = "") {
  return { id: `t${Date.now().toString(36)}${nextId++}`, url, title };
}

// The desktop client's chrome over the content (design C), ported from the
// Instagram theme's tab bar (283, ig-desktop-toolbar.gjs) with the same
// behaviour. There is no header: the sidebar runs the full window height
// (components/desktop-sidebar-head.gjs holds its head) and this draws
// floating capsules over the top of the content. Left: show sidebar (while
// hidden), back and forward, then the tabs. The first tab is the main tab,
// which follows every list page; each topic, and each model in the CAD
// viewer, opens in its own tab (or brings its open tab forward). Tabs
// survive restarts (localStorage); the client's shortcuts (⌘W, ⌃Tab, ⌘1–9,
// ⌘⇧[ ]) arrive as commands. Right: Update (when the client found a new
// version), notifications (Discourse's own user menu) and reload, then the
// account (or Log in / Sign up); on Windows also the window buttons, since
// the client draws its own title bar there. The strip behind the capsules
// drags the window.
export default class DesktopChrome extends Component {
  @service router;
  @service composer;
  @service currentUser;
  @service modal;
  @service dialog;
  @service site;

  @tracked pageTitle = "";
  @tracked collapsed = false;
  @tracked canGoBack = true;
  @tracked canGoForward = true;
  @tracked tabs = [];
  @tracked activeId = null;
  @tracked update = null;
  @tracked updating = false;
  @tracked checking = false;
  @tracked userMenuOpen = false;

  titleObserver = null;
  userMenuClosedAt = 0;
  switchingTo = null;

  constructor() {
    super(...arguments);
    this.app = desktopApp();
    if (!this.app) {
      return;
    }
    window.addEventListener("moaclab-desktop:command", this.onCommand);
    window.addEventListener("moaclab-desktop:update", this.onUpdate);
    this.titleObserver = new MutationObserver(this.syncTitle);
    this.titleObserver.observe(document.head, {
      childList: true,
      characterData: true,
      subtree: true,
    });
    this.router.on("routeDidChange", this.onRouteChange);

    // set, never read, while the component is being created
    this.pageTitle = pageTitleText();
    this.update = this.app.update || null;
    this.collapsed = readStorage(COLLAPSED_KEY) === "1";
    this.initTabs();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    window.removeEventListener("moaclab-desktop:command", this.onCommand);
    window.removeEventListener("moaclab-desktop:update", this.onUpdate);
    this.titleObserver?.disconnect();
    this.router.off("routeDidChange", this.onRouteChange);
  }

  get show() {
    return !!this.app;
  }

  // the desktop layout only: a phone-sized window keeps the mobile view
  get desktopLayout() {
    return this.show && !this.site.mobileView;
  }

  get platformClass() {
    return `rd-app--${this.app?.platform || "macos"}`;
  }

  get isWindows() {
    return this.app?.platform === "windows";
  }

  t(key, options) {
    return i18n(themePrefix(`desktop_app.${key}`), options);
  }

  // ---- tabs ----

  currentUrl() {
    return (
      window.location.pathname + window.location.search + window.location.hash
    );
  }

  initTabs() {
    const url = this.currentUrl();
    const stored = readTabs();
    let tabs = stored || [newTab("/")];
    tabs = tabs.map((tab) => (tab.id ? tab : newTab(tab.url, tab.title)));
    const topic = tabKeyOf(url);
    let active = topic ? tabs.find((tab) => tabKeyOf(tab.url) === topic) : null;
    if (!active && topic) {
      active = newTab(url, this.pageTitle);
      tabs = [...tabs, active];
    }
    if (!active) {
      active = tabs[0];
      active.url = url;
      active.title = this.pageTitle;
    }
    this.tabs = tabs;
    this.activeId = active.id;
    this.saveTabs();
  }

  saveTabs() {
    writeStorage(
      TABS_KEY,
      JSON.stringify({
        tabs: this.tabs.map(({ id, url, title }) => ({ id, url, title })),
      })
    );
  }

  get tabItems() {
    const one = this.tabs.length === 1;
    return this.tabs.map((tab, index) => ({
      ...tab,
      label:
        tab.title || (index === 0 ? this.t("home_tab") : this.t("new_tab")),
      active: tab.id === this.activeId,
      home: index === 0,
      closable: !one && index > 0,
    }));
  }

  @action
  onRouteChange() {
    this.syncHistory();
    this.userMenuOpen = false;
    const url = this.currentUrl();
    const topic = tabKeyOf(url);
    let tabs = [...this.tabs];
    let active;

    if (this.switchingTo) {
      active = tabs.find((tab) => tab.id === this.switchingTo);
      this.switchingTo = null;
    }
    if (!active) {
      if (topic) {
        active = tabs.find((tab) => tabKeyOf(tab.url) === topic);
        if (!active) {
          active = newTab(url);
          const at = tabs.findIndex((tab) => tab.id === this.activeId);
          tabs.splice(at >= 0 ? at + 1 : tabs.length, 0, active);
          // keep the bar short: drop the oldest topic tabs
          const keepId = active.id;
          while (tabs.length > MAX_TABS) {
            const drop = tabs.findIndex((tab, i) => i > 0 && tab.id !== keepId);
            tabs.splice(drop, 1);
          }
        }
      } else {
        active = tabs[0];
      }
    }
    tabs = tabs.map((tab) =>
      tab.id === active.id
        ? { ...tab, url, title: tab.url === url ? tab.title : "" }
        : tab
    );
    this.tabs = tabs;
    this.activeId = active.id;
    this.saveTabs();
    // the new page's title arrives a moment later
    this.syncTitle();
  }

  @action
  selectTab(tab) {
    if (tab.id === this.activeId) {
      return;
    }
    this.switchingTo = tab.id;
    DiscourseURL.routeTo(tab.url);
  }

  @action
  closeTab(tab, event) {
    // auxclick: the middle button only
    if (event?.type === "auxclick" && event.button !== 1) {
      return;
    }
    event?.stopPropagation();
    event?.preventDefault();
    const index = this.tabs.findIndex((t) => t.id === tab.id);
    if (index <= 0) {
      return;
    }
    const tabs = this.tabs.filter((t) => t.id !== tab.id);
    this.tabs = tabs;
    if (tab.id === this.activeId) {
      const next = tabs[Math.min(index, tabs.length - 1)];
      this.activeId = next.id;
      this.switchingTo = next.id;
      DiscourseURL.routeTo(next.url);
    }
    this.saveTabs();
  }

  // the title from the observer: later than the render that read it
  @action
  syncTitle() {
    const title = pageTitleText();
    if (title !== this.pageTitle) {
      this.pageTitle = title;
    }
    const tab = this.tabs.find((t) => t.id === this.activeId);
    if (tab && title && tab.title !== title) {
      this.tabs = this.tabs.map((t) => (t === tab ? { ...t, title } : t));
      this.saveTabs();
    }
  }

  // ---- history ----

  // the Navigation API, where the webview has it (WebView2; newer WebKit)
  syncHistory() {
    const nav = window.navigation;
    if (!nav || typeof nav.canGoBack !== "boolean") {
      return;
    }
    if (nav.canGoBack !== this.canGoBack) {
      this.canGoBack = nav.canGoBack;
    }
    if (nav.canGoForward !== this.canGoForward) {
      this.canGoForward = nav.canGoForward;
    }
  }

  @action
  back() {
    window.history.back();
  }

  @action
  forward() {
    window.history.forward();
  }

  @action
  reload() {
    window.location.reload();
  }

  // the reload button: asks the client for a new version first (clients
  // from 0.1.8 have checkUpdate); offers it if there is one, else reloads
  @action
  async refresh() {
    if (this.checking) {
      return;
    }
    if (!this.app?.checkUpdate) {
      this.reload();
      return;
    }
    this.checking = true;
    let version = null;
    try {
      version = await Promise.race([
        this.app.checkUpdate(),
        new Promise((resolve) => setTimeout(() => resolve(null), 6000)),
      ]);
    } catch {
      version = null;
    }
    if (this.isDestroying || this.isDestroyed) {
      return;
    }
    this.checking = false;
    if (!version) {
      this.reload();
      return;
    }
    this.update = version;
    this.dialog.confirm({
      title: this.t("update_found_title"),
      message: this.t("update_found", { version }),
      confirmButtonLabel: themePrefix("desktop_app.update_now"),
      cancelButtonLabel: themePrefix("desktop_app.update_later"),
      didConfirm: () => this.installUpdate(),
    });
  }

  // ---- sidebar ----

  get toggleLabel() {
    return this.t(this.collapsed ? "show_sidebar" : "hide_sidebar");
  }

  @action
  toggleSidebar() {
    this.collapsed = !this.collapsed;
    writeStorage(COLLAPSED_KEY, this.collapsed ? "1" : "0");
  }

  // ---- update ----

  @action
  onUpdate(event) {
    this.update = event.detail?.version || null;
  }

  get updateLabel() {
    return this.t("update", { version: this.update });
  }

  @action
  async installUpdate() {
    if (this.updating) {
      return;
    }
    this.updating = true;
    try {
      await this.app?.installUpdate?.();
    } finally {
      // on success the client restarts before this runs
      this.updating = false;
    }
  }

  // ---- notifications ----

  get unread() {
    return this.currentUser?.all_unread_notifications_count || 0;
  }

  get unreadLabel() {
    return this.unread > 99 ? "99+" : String(this.unread);
  }

  @action
  toggleUserMenu(value) {
    if (!this.currentUser) {
      DiscourseURL.routeTo("/login");
      return;
    }
    const open = typeof value === "boolean" ? value : !this.userMenuOpen;
    if (!open && this.userMenuOpen) {
      this.userMenuClosedAt = Date.now();
    }
    this.userMenuOpen = open;
  }

  // the menu closes itself on the pointerdown outside it — which the bell
  // is — so a click on the bell right after that must not reopen it
  @action
  bellClick() {
    if (Date.now() - (this.userMenuClosedAt || 0) < 400) {
      return;
    }
    this.toggleUserMenu();
  }

  // ---- commands from the client's menu / shortcuts ----

  @action
  onCommand(event) {
    const command = event.detail?.command;
    if (command === "search") {
      event.preventDefault();
      this.openSearch();
    } else if (command === "new-topic") {
      event.preventDefault();
      this.createTopic();
    } else if (command === "toggle-sidebar") {
      event.preventDefault();
      this.toggleSidebar();
    } else if (command === "notifications" && this.currentUser) {
      event.preventDefault();
      this.toggleUserMenu(true);
    } else if (command === "close-tab") {
      // the only tab left: let the client close the window
      if (this.tabs.length > 1) {
        event.preventDefault();
        const index = this.tabs.findIndex((t) => t.id === this.activeId);
        if (index > 0) {
          this.closeTab(this.tabs[index]);
        }
      }
    } else if (command === "next-tab" || command === "prev-tab") {
      event.preventDefault();
      this.cycleTab(command === "next-tab" ? 1 : -1);
    } else if (/^select-tab-[1-9]$/.test(command || "")) {
      event.preventDefault();
      const n = Number(command.slice(-1));
      // ⌘9: the last tab, as in browsers
      const tab = n === 9 ? this.tabs.at(-1) : this.tabs[n - 1];
      if (tab) {
        this.selectTab(tab);
      }
    }
  }

  cycleTab(step) {
    const count = this.tabs.length;
    if (count < 2) {
      return;
    }
    const index = this.tabs.findIndex((t) => t.id === this.activeId);
    this.selectTab(this.tabs[(index + step + count) % count]);
  }

  @action
  openSearch() {
    if (!document.querySelector(".rd-search-modal")) {
      this.modal.show(DesktopSearchModal);
    }
  }

  @action
  createTopic() {
    if (!this.currentUser) {
      DiscourseURL.routeTo("/login");
      return;
    }
    this.composer.openNewTopic({});
  }

  @action
  minimize() {
    this.app?.minimize();
  }

  @action
  toggleMaximize() {
    this.app?.toggleMaximize();
  }

  @action
  close() {
    this.app?.close();
  }

  // ---- account ----

  get avatar() {
    const template = this.currentUser?.avatar_template;
    return template ? getURL(template.replace("{size}", "64")) : null;
  }

  get profileUrl() {
    return this.currentUser
      ? getURL(`/u/${this.currentUser.username}/summary`)
      : null;
  }

  @action
  logIn() {
    DiscourseURL.routeTo("/login");
  }

  @action
  signUp() {
    DiscourseURL.routeTo("/signup");
  }

  <template>
    {{#if this.desktopLayout}}
      {{bodyClass "rd-app" this.platformClass}}
      {{#if this.collapsed}}
        {{bodyClass "rd-app-sidebar-collapsed"}}
      {{/if}}
    {{/if}}
    {{#if this.show}}
      <div class="rd-app-dragbar" data-tauri-drag-region></div>
      <div class="rd-app-capsule rd-app-tabs">
        {{#if this.collapsed}}
          <button
            type="button"
            class="rd-app-btn rd-app-btn--sidebar"
            title={{this.toggleLabel}}
            aria-label={{this.toggleLabel}}
            aria-pressed="false"
            {{on "click" this.toggleSidebar}}
          ></button>
        {{/if}}
        <button
          type="button"
          class="rd-app-btn rd-app-btn--back"
          title={{this.t "back"}}
          aria-label={{this.t "back"}}
          disabled={{unless this.canGoBack true}}
          {{on "click" this.back}}
        ></button>
        <button
          type="button"
          class="rd-app-btn rd-app-btn--forward"
          title={{this.t "forward"}}
          aria-label={{this.t "forward"}}
          disabled={{unless this.canGoForward true}}
          {{on "click" this.forward}}
        ></button>
        {{#each this.tabItems key="id" as |tab|}}
          <div class="rd-app-tab {{if tab.active 'is-active'}}">
            <button
              type="button"
              class="rd-app-tab__main"
              aria-current={{if tab.active "page"}}
              title={{tab.label}}
              {{on "click" (fn this.selectTab tab)}}
              {{on "auxclick" (fn this.closeTab tab)}}
            >
              {{#if tab.home}}
                <span class="rd-app-tab__home" aria-hidden="true"></span>
              {{/if}}
              <span class="rd-app-tab__title">{{tab.label}}</span>
            </button>
            {{#if tab.closable}}
              <button
                type="button"
                class="rd-app-tab__close"
                aria-label={{this.t "close_tab"}}
                {{on "click" (fn this.closeTab tab)}}
              ></button>
            {{/if}}
          </div>
        {{/each}}
      </div>
      <div class="rd-app-actions">
        {{#if this.update}}
          <button
            type="button"
            class="rd-app-update"
            disabled={{this.updating}}
            {{on "click" this.installUpdate}}
          >
            {{if this.updating (this.t "updating") this.updateLabel}}
          </button>
        {{/if}}
        <div class="rd-app-capsule">
          {{#if this.currentUser}}
            <button
              type="button"
              class="rd-app-btn rd-app-btn--bell
                {{if this.userMenuOpen 'is-open'}}"
              title={{this.t "notifications"}}
              aria-label={{this.t "notifications"}}
              aria-expanded={{if this.userMenuOpen "true" "false"}}
              {{on "click" this.bellClick}}
            >
              {{#if this.unread}}
                <span class="rd-app-badge">{{this.unreadLabel}}</span>
              {{/if}}
            </button>
          {{/if}}
          <button
            type="button"
            class="rd-app-btn rd-app-btn--reload
              {{if this.checking 'is-checking'}}"
            title={{this.t "reload_hint"}}
            aria-label={{this.t "reload"}}
            aria-busy={{if this.checking "true"}}
            {{on "click" this.refresh}}
          ></button>
        </div>
        {{#if this.currentUser}}
          <a class="rd-app-capsule rd-app-account" href={{this.profileUrl}}>
            {{#if this.avatar}}
              <img class="rd-app-account__avatar" src={{this.avatar}} alt="" />
            {{/if}}
            <span
              class="rd-app-account__name"
            >{{this.currentUser.username}}</span>
          </a>
        {{else}}
          <button
            type="button"
            class="rd-app-auth rd-app-auth--login"
            {{on "click" this.logIn}}
          >{{this.t "log_in"}}</button>
          <button
            type="button"
            class="rd-app-auth rd-app-auth--signup"
            {{on "click" this.signUp}}
          >{{this.t "sign_up"}}</button>
        {{/if}}
      </div>
      {{#if this.isWindows}}
        <div class="rd-app-wincontrols">
          <button
            type="button"
            class="rd-app-wc rd-app-wc--min"
            aria-label={{this.t "minimize"}}
            {{on "click" this.minimize}}
          ></button>
          <button
            type="button"
            class="rd-app-wc rd-app-wc--max"
            aria-label={{this.t "maximize"}}
            {{on "click" this.toggleMaximize}}
          ></button>
          <button
            type="button"
            class="rd-app-wc rd-app-wc--close"
            aria-label={{this.t "close"}}
            {{on "click" this.close}}
          ></button>
        </div>
      {{/if}}
      {{#if this.userMenuOpen}}
        <div class="rd-app-usermenu">
          <UserMenuWrapper @toggleUserMenu={{this.toggleUserMenu}} />
        </div>
      {{/if}}
    {{/if}}
  </template>
}
