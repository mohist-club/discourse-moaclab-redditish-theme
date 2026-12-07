import { click, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { cloneJSON } from "discourse/lib/object";
import discoveryFixture from "discourse/tests/fixtures/discovery-fixtures";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const commands = [];

// The client's bridge must exist before the app boots (theme initializers
// run then), so each module installs it in a beforeEach hook.
function fakeClient(platform) {
  commands.length = 0;
  window.moaclabDesktop = {
    platform,
    version: "0.2.0",
    material: "glass",
    update: null,
    command(name) {
      commands.push(name);
      window.dispatchEvent(
        new CustomEvent("moaclab-desktop:command", {
          detail: { command: name },
          cancelable: true,
        })
      );
    },
    minimize() {},
    toggleMaximize() {},
    close() {},
  };
}

function clientModule(platform, needs) {
  needs.user();
  needs.pretender((server, helper) => {
    server.get("/leaderboard/1.json", () =>
      helper.response({ leaderboard: { id: 1 }, users: [] })
    );
    server.get("/read.json", () =>
      helper.response(cloneJSON(discoveryFixture["/latest.json"]))
    );
  });
  if (platform) {
    needs.hooks.beforeEach(() => fakeClient(platform));
  }
  needs.hooks.afterEach(function () {
    delete window.moaclabDesktop;
    try {
      window.localStorage.removeItem("moaclab-desktop-tabs");
      window.localStorage.removeItem("moaclab-desktop-sidebar-collapsed");
    } catch {
      // storage blocked
    }
  });
}

acceptance("Redditish Theme | desktop client mode (macOS)", function (needs) {
  clientModule("macos", needs);

  test("draws the client chrome inside the client", async function (assert) {
    await visit("/latest");

    assert.dom(document.body).hasClass("rd-app");
    assert.dom(document.body).hasClass("rd-app--macos");
    assert.dom(".rd-app-sidehead .rd-app-btn--search").exists();
    assert.dom(".rd-app-sidehead .rd-app-create").exists();
    assert.dom(".rd-app-tabs .rd-app-tab.is-active").exists({ count: 1 });
    assert.dom(".rd-app-actions .rd-app-account").exists();
    assert.dom(".rd-app-wincontrols").doesNotExist();

    await click(".rd-app-sidehead .rd-app-btn--sidebar");
    assert.deepEqual(commands, ["toggle-sidebar"]);
    assert.dom(document.body).hasClass("rd-app-sidebar-collapsed");
    assert.dom(".rd-app-tabs .rd-app-btn--sidebar").exists();
  });
});

acceptance("Redditish Theme | desktop client mode (Windows)", function (needs) {
  clientModule("windows", needs);

  test("adds window buttons on Windows", async function (assert) {
    await visit("/latest");

    assert.dom(document.body).hasClass("rd-app--windows");
    assert.dom(".rd-app-wincontrols .rd-app-wc").exists({ count: 3 });
  });
});

acceptance("Redditish Theme | desktop client mode (browser)", function (needs) {
  clientModule(null, needs);

  test("changes nothing in a browser", async function (assert) {
    await visit("/latest");

    assert.dom(document.body).doesNotHaveClass("rd-app");
    assert.dom(".rd-app-sidehead").doesNotExist();
    assert.dom(".rd-app-tabs").doesNotExist();
  });
});
