import { click, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { cloneJSON } from "discourse/lib/object";
import discoveryFixture from "discourse/tests/fixtures/discovery-fixtures";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const SECTION = ".sidebar-section-wrapper[data-section-name='moaclab-studios']";
const STUDIO = `${SECTION} .sidebar-section-link[data-link-name^='moaclab-studio-']`;

acceptance("Redditish Theme | sidebar studios", function (needs) {
  needs.user();

  needs.pretender((server, helper) => {
    server.get("/leaderboard/1.json", () =>
      helper.response({ leaderboard: { id: 1 }, users: [] })
    );
    server.get("/read.json", () =>
      helper.response(cloneJSON(discoveryFixture["/latest.json"]))
    );
    server.post("/category/:id/notifications", () =>
      helper.response({ success: "OK" })
    );
  });

  needs.hooks.beforeEach(function () {
    this.saved = {
      id: settings.sidebar_studios_category_id,
      count: settings.sidebar_studios_count,
    };
  });

  needs.hooks.afterEach(function () {
    settings.sidebar_studios_category_id = this.saved.id;
    settings.sidebar_studios_count = this.saved.count;
  });

  function useFixtureParent(container) {
    const categories = container.lookup("service:site").categories;
    const child = categories.find((category) => category.parent_category_id);
    const parentId = child.parent_category_id;
    settings.sidebar_studios_category_id = parentId;
    return categories.filter(
      (category) => category.parent_category_id === parentId
    );
  }

  test("lists the subcategories with a follow star", async function (assert) {
    const studios = useFixtureParent(this.container);
    settings.sidebar_studios_count = 10;

    await visit("/latest");

    assert.dom(SECTION).exists();
    assert.dom(`${SECTION} [data-link-name='moaclab-studios-all']`).exists();
    assert.dom(STUDIO).exists({ count: Math.min(studios.length, 10) });
    assert.dom(`${SECTION} .moaclab-studio-star`).exists();
  });

  test("starring follows the studio and moves it to the top", async function (assert) {
    const studios = useFixtureParent(this.container);
    studios.forEach((category) => category.set("notification_level", 1));
    const last = studios.at(-1);

    await visit("/latest");
    await click(
      `${SECTION} [data-list-item-name='moaclab-studio-${last.id}'] .moaclab-studio-star, ${SECTION} [data-link-name='moaclab-studio-${last.id}'] .moaclab-studio-star`
    );

    assert.strictEqual(last.notification_level, 3, "uses Watching");
    const first = document.querySelector(STUDIO);
    assert.strictEqual(
      first.dataset.linkName,
      `moaclab-studio-${last.id}`,
      "followed studio is listed first"
    );
    assert
      .dom(".moaclab-studio-star", first.closest("li"))
      .hasClass("is-followed");
  });

  test("show all expands the list", async function (assert) {
    const studios = useFixtureParent(this.container);
    settings.sidebar_studios_count = 1;

    await visit("/latest");

    if (studios.length < 2) {
      assert.dom(`${SECTION} .moaclab-studios-toggle`).doesNotExist();
      return;
    }

    assert.dom(STUDIO).exists({ count: 1 });
    await click(`${SECTION} .moaclab-studios-toggle`);
    assert.dom(STUDIO).exists({ count: studios.length });
  });
});
