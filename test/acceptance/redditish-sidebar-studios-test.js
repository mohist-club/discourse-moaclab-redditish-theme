import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { cloneJSON } from "discourse/lib/object";
import discoveryFixture from "discourse/tests/fixtures/discovery-fixtures";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const SECTION = ".sidebar-section-wrapper[data-section-name='moaclab-studios']";
const STUDIO = `${SECTION} .sidebar-section-link[data-link-name^='moaclab-studio-']`;

let activityOrder = [];

acceptance("Redditish Theme | sidebar studios", function (needs) {
  needs.user();

  needs.pretender((server, helper) => {
    server.get("/leaderboard/1.json", () =>
      helper.response({ leaderboard: { id: 1 }, users: [] })
    );
    server.get("/read.json", () =>
      helper.response(cloneJSON(discoveryFixture["/latest.json"]))
    );
    const latest = () =>
      helper.response({
        users: [],
        topic_list: {
          topics: activityOrder.map((categoryId, index) => ({
            id: 9000 + index,
            title: `Topic ${index}`,
            category_id: categoryId,
          })),
        },
      });
    server.get("/c/:slug/:id/l/latest.json", latest);
    // A studio's own page needs a complete topic list payload.
    server.get("/c/:parent/:slug/:id/l/latest.json", () =>
      helper.response(cloneJSON(discoveryFixture["/latest.json"]))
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
    activityOrder = [];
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

  test("lists studios by recent activity without stars or show all", async function (assert) {
    const studios = useFixtureParent(this.container);
    settings.sidebar_studios_count = 10;
    const last = studios.at(-1);
    activityOrder = [last.id];

    await visit("/latest");

    assert.dom(SECTION).exists();
    assert.dom(`${SECTION} [data-link-name='moaclab-studios-all']`).exists();
    assert.dom(STUDIO).exists({ count: Math.min(studios.length, 10) });
    assert.strictEqual(
      document.querySelector(STUDIO).dataset.linkName,
      `moaclab-studio-${last.id}`,
      "the most recently active studio is first"
    );
    assert.dom(`${SECTION} .moaclab-studio-star`).doesNotExist();
    assert.dom(`${SECTION} .moaclab-studios-more`).doesNotExist();
  });

  test("shows only the configured number of studios", async function (assert) {
    useFixtureParent(this.container);
    settings.sidebar_studios_count = 1;

    await visit("/latest");

    assert.dom(STUDIO).exists({ count: 1 });
    assert.dom(`${SECTION} .moaclab-studios-more`).doesNotExist();
  });

  test("fills the row of the studio being viewed", async function (assert) {
    const studios = useFixtureParent(this.container);
    settings.sidebar_studios_count = 10;
    const studio = studios[0];
    activityOrder = [studio.id];

    await visit(studio.url);

    assert
      .dom(`${SECTION} [data-link-name='moaclab-studio-${studio.id}']`)
      .hasClass("active");
    assert.dom(`${SECTION} .sidebar-section-link.active`).exists({ count: 1 });
  });
});
