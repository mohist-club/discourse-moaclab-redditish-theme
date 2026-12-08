import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import icon from "discourse/helpers/d-icon";
import { clipboardCopy } from "discourse/lib/utilities";
import { i18n } from "discourse-i18n";

// 类别社区链接：数据来自 discourse-moaclab-tools 的类别自定义字段
// moaclab_website / moaclab_discord / moaclab_qq（类别设置 → 社区链接）
function httpUrl(value) {
  const text = (value || "").toString().trim();
  if (!text) {
    return null;
  }
  try {
    const url = new URL(text);
    return ["http:", "https:"].includes(url.protocol) ? url : null;
  } catch {
    return null;
  }
}

export default class SidebarCategoryLinks extends Component {
  @service toasts;

  get fields() {
    return this.args.category?.custom_fields || {};
  }

  get links() {
    const links = [];

    const website = httpUrl(this.fields.moaclab_website);
    if (website) {
      links.push({
        key: "website",
        icon: "globe",
        label: i18n(themePrefix("category_links.website")),
        detail: website.hostname.replace(/^www\./, ""),
        href: website.href,
      });
    }

    const discord = httpUrl(this.fields.moaclab_discord);
    if (discord) {
      links.push({
        key: "discord",
        icon: "fab-discord",
        label: "Discord",
        href: discord.href,
      });
    }

    const qq = (this.fields.moaclab_qq || "").toString().trim();
    if (qq) {
      const qqUrl = httpUrl(qq);
      links.push({
        key: "qq",
        icon: "fab-qq",
        label: i18n(themePrefix("category_links.qq")),
        detail: qqUrl ? null : qq,
        href: qqUrl?.href,
        copy: qqUrl ? null : qq,
      });
    }

    return links;
  }

  @action
  async copy(value) {
    await clipboardCopy(value);
    this.toasts.success({
      duration: "short",
      data: { message: i18n(themePrefix("category_links.qq_copied")) },
    });
  }

  <template>
    {{#if this.links.length}}
      <div class="moaclab-category-links">
        <h4>{{i18n (themePrefix "category_links.title")}}</h4>
        {{#each this.links as |link|}}
          {{#if link.href}}
            <a
              class="moaclab-category-link -{{link.key}}"
              href={{link.href}}
              target="_blank"
              rel="noopener noreferrer nofollow"
            >
              {{icon link.icon}}
              <span class="moaclab-category-link__label">{{link.label}}</span>
              {{#if link.detail}}
                <span
                  class="moaclab-category-link__detail"
                >{{link.detail}}</span>
              {{/if}}
            </a>
          {{else}}
            <button
              type="button"
              class="moaclab-category-link -{{link.key}}"
              title={{i18n (themePrefix "category_links.qq_copy")}}
              {{on "click" (fn this.copy link.copy)}}
            >
              {{icon link.icon}}
              <span class="moaclab-category-link__label">{{link.label}}</span>
              <span class="moaclab-category-link__detail">{{link.detail}}</span>
              {{icon "copy" class="moaclab-category-link__copy"}}
            </button>
          {{/if}}
        {{/each}}
      </div>
    {{/if}}
  </template>
}
