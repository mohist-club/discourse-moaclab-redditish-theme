import { click, currentURL, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { cloneJSON } from "discourse/lib/object";
import discoveryFixture from "discourse/tests/fixtures/discovery-fixtures";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const BUTTON = ".d-header .moaclab-header-create__button";

acceptance("Redditish Theme | header create button", function (needs) {
  needs.user({ can_create_topic: true });

  needs.pretender((server, helper) => {
    server.get("/leaderboard/1.json", () =>
      helper.response({ leaderboard: { id: 1 }, users: [] })
    );
    server.get("/read.json", () =>
      helper.response(cloneJSON(discoveryFixture["/latest.json"]))
    );
  });

  test("opens the composer and replaces the homepage welcome card", async function (assert) {
    await visit("/latest");

    assert.dom(BUTTON).exists("the header shows a create button");
    assert.dom(".custom-right-sidebar_welcome").doesNotExist();

    await click(BUTTON);
    assert.dom("#reply-control.open").exists("the composer opens");
  });
});

acceptance("Redditish Theme | header create button (guest)", function (needs) {
  needs.pretender((server, helper) => {
    server.get("/leaderboard/1.json", () =>
      helper.response({ leaderboard: { id: 1 }, users: [] })
    );
  });

  test("asks guests to log in", async function (assert) {
    await visit("/latest");
    await click(BUTTON);
    const prompted =
      Boolean(document.querySelector(".login-modal, .login-page")) ||
      currentURL().startsWith("/login");
    assert.true(prompted, "the login prompt opens");
  });
});
