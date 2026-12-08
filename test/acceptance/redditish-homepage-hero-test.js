import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { cloneJSON } from "discourse/lib/object";
import discoveryFixture from "discourse/tests/fixtures/discovery-fixtures";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const SELECTOR = ".moaclab-home-gb";
const KEYS = [
  "homepage_gb_enabled",
  "homepage_gb_works",
  "homepage_hero_tag",
  "homepage_hero_count",
  "homepage_hero_order",
  "homepage_hero_skip_closed",
  "homepage_leaderboard_enabled",
];
let tagRequests;
let categoryId;

function tagTopic(id, title, extra = {}) {
  return {
    id,
    title,
    slug: `topic-${id}`,
    category_id: categoryId,
    views: 430,
    image_url: `https://moaclab.com/uploads/${id}.jpeg`,
    visible: true,
    closed: false,
    archived: false,
    ...extra,
  };
}

acceptance("Redditish Theme | homepage hero", function (needs) {
  needs.settings({ top_menu: "latest|hot|top|categories" });

  needs.hooks.beforeEach(function () {
    this.saved = Object.fromEntries(KEYS.map((key) => [key, settings[key]]));
    settings.homepage_gb_enabled = true;
    settings.homepage_gb_works = [];
    settings.homepage_hero_tag = "首页推荐";
    settings.homepage_hero_count = 5;
    settings.homepage_hero_order = "created";
    settings.homepage_hero_skip_closed = true;
    settings.homepage_leaderboard_enabled = false;
  });

  needs.hooks.afterEach(function () {
    KEYS.forEach((key) => (settings[key] = this.saved[key]));
  });

  needs.pretender((server, helper) => {
    tagRequests = [];
    server.get("/tag/:tag/l/latest.json", (request) => {
      tagRequests.push(request);
      return helper.response({
        topic_list: {
          topics: [
            tagTopic(2657, "【GB】BOT60% CE社区定制版"),
            tagTopic(2656, "【IC】360GT"),
            tagTopic(2600, "【GB】已结束的团", { closed: true }),
            tagTopic(2601, "没有前缀的话题"),
          ],
        },
      });
    });
    server.get("/t/:id.json", (request) =>
      helper.response({
        id: Number(request.params.id),
        title: "【GB】手动置顶",
        category_id: 1,
        views: 12,
        post_stream: { posts: [{ post_number: 1, cooked: "<p>no image</p>" }] },
      })
    );
    server.get("/hot.json", () =>
      helper.response(cloneJSON(discoveryFixture["/latest.json"]))
    );
  });

  test("builds slides from tagged topics and skips closed ones", async function (assert) {
    categoryId = this.owner.lookup("service:site").categories[0].id;
    await visit("/latest");

    assert.strictEqual(tagRequests.length, 1);
    assert.true(
      tagRequests[0].url.includes(
        `/tag/${encodeURIComponent("首页推荐")}/l/latest.json`
      ),
      "requests the configured tag"
    );
    assert.strictEqual(tagRequests[0].queryParams.order, "created");

    assert.dom(`${SELECTOR}__slide`).exists({ count: 3 });
    assert.dom(`${SELECTOR}__slide[data-topic-id="2600"]`).doesNotExist();

    const first = `${SELECTOR}__slide:nth-child(1)`;
    assert.dom(`${first} strong`).hasText("BOT60% CE社区定制版");
    assert.dom(`${first} ${SELECTOR}__badge--gb`).exists();
    assert.dom(first).hasAttribute("href", "/t/topic-2657/2657");
    assert
      .dom(`${first} img`)
      .hasAttribute("src", "https://moaclab.com/uploads/2657.jpeg");

    assert
      .dom(`${SELECTOR}__slide:nth-child(2) ${SELECTOR}__badge--ic`)
      .exists();
    assert
      .dom(`${SELECTOR}__slide:nth-child(3) ${SELECTOR}__badge--category`)
      .exists("falls back to the category name without a prefix");
  });

  test("puts pinned topics first, dedupes and respects the count", async function (assert) {
    settings.homepage_gb_works = [
      { title: "手动置顶", topic_url: "/t/topic/2656" },
    ];
    settings.homepage_hero_count = 2;

    await visit("/latest");

    assert.dom(`${SELECTOR}__slide`).exists({ count: 2 });
    assert
      .dom(`${SELECTOR}__slide:nth-child(1)`)
      .hasAttribute("data-topic-id", "2656");
    assert.dom(`${SELECTOR}__slide:nth-child(1) strong`).hasText("手动置顶");
    assert
      .dom(`${SELECTOR}__slide:nth-child(2)`)
      .hasAttribute("data-topic-id", "2657");
  });

  test("only uses the pinned list when the tag is empty", async function (assert) {
    settings.homepage_hero_tag = "";
    settings.homepage_gb_works = [
      { title: "手动置顶", topic_url: "/t/topic/2656" },
    ];

    await visit("/latest");

    assert.strictEqual(tagRequests.length, 0);
    assert.dom(`${SELECTOR}__slide`).exists({ count: 1 });
  });

  test("is not shown on other lists", async function (assert) {
    await visit("/hot");

    assert.dom(SELECTOR).doesNotExist();
    assert.strictEqual(tagRequests.length, 0);
  });
});
