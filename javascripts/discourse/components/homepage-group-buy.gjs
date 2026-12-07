import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { concat, fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { htmlSafe } from "@ember/template";

function safeUrl(value, image) {
  if (typeof value !== "string" || !value.trim()) {
    return null;
  }
  try {
    const url = new URL(value, window.location.origin);
    if (
      url.protocol !== "https:" ||
      (!image && url.origin !== window.location.origin)
    ) {
      return null;
    }
    return url.href;
  } catch {
    return null;
  }
}

function configuredItems() {
  const rawItems = Array.isArray(settings.homepage_gb_works)
    ? settings.homepage_gb_works
    : [];
  return rawItems.flatMap((item) => {
    const title = typeof item?.title === "string" ? item.title.trim() : "";
    const topic = safeUrl(item?.topic_url, false);
    const path = topic && new URL(topic).pathname;
    const match = path?.match(/\/t\/(?:[^/]+\/)?(\d+)(?:\/\d+)?\/?$/);
    return title && match ? [{ title, topic, topicId: match[1] }] : [];
  });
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
    const response = await fetch(`/t/${item.topicId}.json`, {
      credentials: "same-origin",
      signal,
    });
    if (!response.ok) {
      return item;
    }
    const data = await response.json();
    const firstPost = data.post_stream?.posts?.find(
      (post) => post.post_number === 1
    );
    if (!firstPost?.cooked) {
      return item;
    }
    const document = new DOMParser().parseFromString(
      firstPost.cooked,
      "text/html"
    );
    const image = document.querySelector(
      "img:not(.emoji):not(.avatar):not(.thumbnail-avatar)"
    );
    return { ...item, ...imageSources(image) };
  } catch {
    return item;
  }
}

export default class HomepageGroupBuy extends Component {
  @tracked index = 0;
  @tracked items = configuredItems();
  hovering = false;
  focused = false;

  constructor() {
    super(...arguments);
    this.abortController = new AbortController();
    this.loadImages();
    if (this.items.length > 1) {
      this.timer = window.setInterval(() => {
        if (
          !this.hovering &&
          !this.focused &&
          !window.matchMedia("(prefers-reduced-motion: reduce)").matches
        ) {
          this.index = (this.index + 1) % this.items.length;
        }
      }, 6000);
    }
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.abortController.abort();
    window.clearInterval(this.timer);
  }

  async loadImages() {
    const items = await Promise.all(
      this.items.map((item) =>
        fetchTopicImage(item, this.abortController.signal)
      )
    );
    if (!this.abortController.signal.aborted) {
      this.items = items;
    }
  }

  get slides() {
    return this.items.map((item, index) => ({
      ...item,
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
        aria-label="社区 GB 作品"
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
                <span class="moaclab-home-gb__label">社区作品 · GB</span>
                <strong>{{item.title}}</strong>
                <span class="moaclab-home-gb__link">查看作品 →</span>
              </span>
            </a>
          {{/each}}
        </div>
        {{#if this.multiple}}
          <div class="moaclab-home-gb__dots" aria-label="选择作品">
            {{#each this.slides as |item|}}
              <button
                class="moaclab-home-gb__dot {{if item.active 'is-active'}}"
                type="button"
                aria-label={{concat "切换到第 " item.position " 个作品"}}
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
