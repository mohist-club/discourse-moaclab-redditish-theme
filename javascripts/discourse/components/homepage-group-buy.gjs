import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { htmlSafe } from "@ember/template";
import { ajax } from "discourse/lib/ajax";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";

function safeUrl(value, image) {
  if (typeof value !== "string" || !value.trim()) {
    return null;
  }
  try {
    const url = new URL(value, window.location.origin);
    if (url.origin === window.location.origin) {
      return url.href;
    }
    if (!image || url.protocol !== "https:") {
      return null;
    }
    return url.href;
  } catch {
    return null;
  }
}

function topicIdFromUrl(topic) {
  const path = topic && new URL(topic).pathname;
  return path?.match(/\/t\/(?:[^/]+\/)?(\d+)(?:\/\d+)?\/?$/)?.[1];
}

function configuredItems() {
  const rawItems = Array.isArray(settings.homepage_gb_works)
    ? settings.homepage_gb_works
    : [];
  return rawItems.flatMap((item) => {
    const title = typeof item?.title === "string" ? item.title.trim() : "";
    const topic = safeUrl(item?.topic_url, false);
    const topicId = topicIdFromUrl(topic);
    return title && topicId ? [{ title, topic, topicId, manual: true }] : [];
  });
}

// "【GB】moaclab 360GT" -> { prefix: "GB", title: "moaclab 360GT" }
export function splitTitlePrefix(rawTitle) {
  const title = typeof rawTitle === "string" ? rawTitle.trim() : "";
  const match = title.match(/^[【[]\s*([^】\]]{1,12}?)\s*[】\]]\s*(.+)$/u);
  return match
    ? { prefix: match[1], title: match[2].trim() }
    : { prefix: null, title };
}

function heroTag() {
  return typeof settings.homepage_hero_tag === "string"
    ? settings.homepage_hero_tag.trim()
    : "";
}

function heroCount() {
  const count = Number(settings.homepage_hero_count);
  return Number.isInteger(count) && count > 0 ? count : 5;
}

async function fetchTaggedItems(signal) {
  const tag = heroTag();
  if (!tag) {
    return [];
  }
  const order =
    settings.homepage_hero_order === "activity" ? {} : { order: "created" };
  try {
    const data = await ajax(`/tag/${encodeURIComponent(tag)}/l/latest.json`, {
      data: order,
    });
    if (signal.aborted) {
      return [];
    }
    const topics = data.topic_list?.topics || [];
    return topics.flatMap((topic) => {
      if (
        !topic?.id ||
        topic.visible === false ||
        (settings.homepage_hero_skip_closed && (topic.closed || topic.archived))
      ) {
        return [];
      }
      const { prefix, title } = splitTitlePrefix(topic.title);
      return title
        ? [
            {
              title,
              prefix,
              topic: getURL(`/t/${topic.slug || "topic"}/${topic.id}`),
              topicId: String(topic.id),
              categoryId: topic.category_id,
              views: topic.views,
              image: safeUrl(topic.image_url, true) || undefined,
            },
          ]
        : [];
    });
  } catch {
    return [];
  }
}

// Cooked images list their larger optimized copies as `url 1.5x, url 2x`.
// Those descriptors are relative to the 690px post width, so convert them to
// widths; the banner is much wider than a post and needs the larger copies.
function imageSources(image) {
  const src = safeUrl(image?.getAttribute("src"), true);
  if (!src) {
    return {};
  }
  const baseWidth = Number(image.getAttribute("width"));
  const srcset = image.getAttribute("srcset");
  if (!(baseWidth > 0) || !srcset) {
    return { image: src };
  }
  const candidates = new Map([[baseWidth, src]]);
  srcset.split(",").forEach((entry) => {
    const [url, descriptor = "1x"] = entry.trim().split(/\s+/);
    const density = Number.parseFloat(descriptor);
    const safe = safeUrl(url, true);
    if (safe && descriptor.endsWith("x") && density > 0) {
      candidates.set(Math.round(baseWidth * density), safe);
    }
  });
  if (candidates.size < 2) {
    return { image: src };
  }
  const sorted = [...candidates].sort(([a], [b]) => a - b);
  return {
    image: sorted.at(-1)[1],
    imageSrcset: sorted.map(([width, url]) => `${url} ${width}w`).join(", "),
  };
}

async function fetchTopicImage(item, signal) {
  try {
    const data = await ajax(`/t/${item.topicId}.json`);
    if (signal.aborted) {
      return item;
    }
    const firstPost = data.post_stream?.posts?.find(
      (post) => post.post_number === 1
    );
    if (!firstPost?.cooked) {
      return {
        ...item,
        prefix:
          item.prefix === undefined
            ? splitTitlePrefix(data.title).prefix
            : item.prefix,
        categoryId: item.categoryId ?? data.category_id,
        views: item.views ?? data.views,
      };
    }
    const document = new DOMParser().parseFromString(
      firstPost.cooked,
      "text/html"
    );
    const image = document.querySelector(
      "img:not(.emoji):not(.avatar):not(.thumbnail-avatar)"
    );
    const meta = {
      prefix:
        item.prefix === undefined
          ? splitTitlePrefix(data.title).prefix
          : item.prefix,
      categoryId: item.categoryId ?? data.category_id,
      views: item.views ?? data.views,
    };
    const sources = imageSources(image);
    return { ...item, ...meta, ...(sources.image ? sources : {}) };
  } catch {
    return item;
  }
}

const BADGES = { GB: "gb", IC: "ic" };

export default class HomepageGroupBuy extends Component {
  @service site;

  @tracked index = 0;
  @tracked items = configuredItems().slice(0, heroCount());
  hovering = false;
  focused = false;

  constructor() {
    super(...arguments);
    this.abortController = new AbortController();
    this.load();
    this.timer = window.setInterval(() => {
      if (
        this.items.length > 1 &&
        !this.hovering &&
        !this.focused &&
        !window.matchMedia("(prefers-reduced-motion: reduce)").matches
      ) {
        this.index = (this.index + 1) % this.items.length;
      }
    }, 6000);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.abortController.abort();
    window.clearInterval(this.timer);
  }

  async load() {
    const { signal } = this.abortController;
    const manual = this.items;
    const tagged = await fetchTaggedItems(signal);
    if (signal.aborted) {
      return;
    }
    const seen = new Set(manual.map((item) => item.topicId));
    const merged = [
      ...manual,
      ...tagged.filter((item) => !seen.has(item.topicId)),
    ].slice(0, heroCount());
    this.items = merged;
    if (this.index >= merged.length) {
      this.index = 0;
    }

    const items = await Promise.all(
      merged.map((item) => fetchTopicImage(item, signal))
    );
    if (!signal.aborted) {
      this.items = items;
    }
  }

  badgeFor(item) {
    if (item.prefix) {
      const key = BADGES[item.prefix.toUpperCase()];
      return {
        text: key
          ? i18n(themePrefix(`homepage_hero.badge_${key}`))
          : item.prefix,
        kind: key || "other",
      };
    }
    const category = this.site.categories?.find(
      (c) => c.id === item.categoryId
    );
    return category ? { text: category.name, kind: "category" } : null;
  }

  metaFor(item) {
    const parts = [];
    if (Number.isFinite(item.views) && item.views > 0) {
      parts.push(
        i18n(themePrefix("homepage_hero.views"), { count: item.views })
      );
    }
    const category = this.site.categories?.find(
      (c) => c.id === item.categoryId
    );
    if (category && item.prefix) {
      parts.push(category.name);
    }
    return parts.join(" · ");
  }

  get slides() {
    return this.items.map((item, index) => ({
      ...item,
      badge: this.badgeFor(item),
      meta: this.metaFor(item),
      index,
      position: index + 1,
      active: index === this.index,
      tabIndex: index === this.index ? 0 : -1,
    }));
  }

  get trackStyle() {
    return htmlSafe(`transform: translateX(-${this.index * 100}%);`);
  }

  get multiple() {
    return this.items.length > 1;
  }

  @action
  select(index) {
    this.index = index;
  }

  @action
  pauseHover() {
    this.hovering = true;
  }

  @action
  resumeHover() {
    this.hovering = false;
  }

  @action
  pauseFocus() {
    this.focused = true;
  }

  @action
  resumeFocus(event) {
    if (!event.currentTarget.contains(event.relatedTarget)) {
      this.focused = false;
    }
  }

  <template>
    {{#if this.items.length}}
      <section
        class="moaclab-home-gb {{if this.multiple 'moaclab-home-gb--multiple'}}"
        aria-label={{i18n (themePrefix "homepage_hero.label")}}
        {{on "mouseenter" this.pauseHover}}
        {{on "mouseleave" this.resumeHover}}
        {{on "focusin" this.pauseFocus}}
        {{on "focusout" this.resumeFocus}}
      >
        <div class="moaclab-home-gb__track" style={{this.trackStyle}}>
          {{#each this.slides as |item|}}
            <a
              class="moaclab-home-gb__slide"
              href={{item.topic}}
              tabindex={{item.tabIndex}}
              aria-hidden={{if item.active "false" "true"}}
              data-topic-id={{item.topicId}}
            >
              {{#if item.image}}
                <img
                  src={{item.image}}
                  srcset={{item.imageSrcset}}
                  sizes="(max-width: 767px) 100vw, 1100px"
                  alt=""
                />
              {{/if}}
              <span class="moaclab-home-gb__content">
                {{#if item.badge}}
                  <span
                    class="moaclab-home-gb__badge moaclab-home-gb__badge--{{item.badge.kind}}"
                  >{{item.badge.text}}</span>
                {{/if}}
                <strong>{{item.title}}</strong>
                <span class="moaclab-home-gb__link">
                  {{#if item.meta}}{{item.meta}} · {{/if}}{{i18n
                    (themePrefix "homepage_hero.view")
                  }}
                </span>
              </span>
            </a>
          {{/each}}
        </div>
        {{#if this.multiple}}
          <div
            class="moaclab-home-gb__dots"
            aria-label={{i18n (themePrefix "homepage_hero.choose")}}
          >
            {{#each this.slides as |item|}}
              <button
                class="moaclab-home-gb__dot {{if item.active 'is-active'}}"
                type="button"
                aria-label={{i18n
                  (themePrefix "homepage_hero.go_to")
                  position=item.position
                }}
                aria-current={{if item.active "true" "false"}}
                {{on "click" (fn this.select item.index)}}
              ></button>
            {{/each}}
          </div>
        {{/if}}
      </section>
    {{/if}}
  </template>
}
