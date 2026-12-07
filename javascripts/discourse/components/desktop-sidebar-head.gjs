import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";
import { desktopApp } from "../lib/desktop-app";

// The head of the desktop client's full-height sidebar (design C), above the
// sidebar sections: room for the macOS window buttons with Search (⌘K) and
// Hide sidebar beside them, then the wordmark and a large Create button.
// The buttons go through the client's own commands, which
// components/desktop-chrome.gjs handles, so menu items, shortcuts and these
// buttons behave the same.
export default class DesktopSidebarHead extends Component {
  app = desktopApp();

  get show() {
    return !!this.app;
  }

  get homeUrl() {
    return getURL("/");
  }

  t(key) {
    return i18n(themePrefix(`desktop_app.${key}`));
  }

  @action
  run(command) {
    this.app?.command(command);
  }

  @action
  search() {
    this.run("search");
  }

  @action
  hide() {
    this.run("toggle-sidebar");
  }

  @action
  create() {
    this.run("new-topic");
  }

  <template>
    {{#if this.show}}
      <div class="rd-app-sidehead">
        <div class="rd-app-sidehead__bar" data-tauri-drag-region>
          <button
            type="button"
            class="rd-app-btn rd-app-btn--search"
            title={{this.t "search"}}
            aria-label={{this.t "search"}}
            {{on "click" this.search}}
          ></button>
          <button
            type="button"
            class="rd-app-btn rd-app-btn--sidebar"
            title={{this.t "hide_sidebar"}}
            aria-label={{this.t "hide_sidebar"}}
            aria-pressed="true"
            {{on "click" this.hide}}
          ></button>
        </div>
        <a
          class="rd-app-wordmark"
          href={{this.homeUrl}}
          title={{this.t "home"}}
        >
          <span>moaclab</span><span class="rd-app-wordmark__dot">.</span>
        </a>
        <button type="button" class="rd-app-create" {{on "click" this.create}}>
          <span class="rd-app-create__ico" aria-hidden="true"></span>
          {{this.t "create"}}
        </button>
      </div>
    {{/if}}
  </template>
}
