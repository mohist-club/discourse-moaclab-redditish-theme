import { tracked } from "@glimmer/tracking";
import { apiInitializer } from "discourse/lib/api";
import { ajax } from "discourse/lib/ajax";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";

// Pages of the parent's latest list to read when ranking studios by activity.
const ACTIVITY_PAGES = 3;

export default apiInitializer((api) => {
  if (!settings.sidebar_show_categories_section) {
    document.documentElement.classList.add("moaclab-hide-sidebar-categories");
  }

  if (!settings.sidebar_studios_enabled) {
    return;
  }

  const site = api.container.lookup("service:site");
  const router = api.container.lookup("service:router");

  // Links built from href get no active class from core, so mark the row
  // for the page being viewed, the same way the main navigation does.
  const isCurrent = (path) => {
    const current = (router.currentURL || "").split(/[?#]/)[0];
    const target = path.replace(/\/+$/, "");
    return current === target || current.startsWith(`${target}/`);
  };
  const linkClass = (base, path) => (isCurrent(path) ? `${base} active` : base);
  const parentId = () => Number(settings.sidebar_studios_category_id);
  const limit = () => Number(settings.sidebar_studios_count) || 10;

  api.addSidebarSection(
    (BaseCustomSidebarSection, BaseCustomSidebarSectionLink) => {
      class StudioLink extends BaseCustomSidebarSectionLink {
        constructor(category) {
          super(...arguments);
          this.category = category;
        }

        get name() {
          return `moaclab-studio-${this.category.id}`;
        }

        get classNames() {
          return linkClass("moaclab-studio-link", this.category.url);
        }

        get href() {
          return getURL(this.category.url);
        }

        get title() {
          return this.category.name;
        }

        get text() {
          return this.category.name;
        }

        get prefixType() {
          return this.category.uploaded_logo?.url ? "image" : "text";
        }

        get prefixValue() {
          const logo = this.category.uploaded_logo?.url;
          return logo
            ? getURL(logo)
            : Array.from(this.category.name.trim() || "?")[0];
        }

        get prefixCSSClass() {
          return "moaclab-studio-logo";
        }
      }

      class AllStudiosLink extends BaseCustomSidebarSectionLink {
        constructor(parent) {
          super(...arguments);
          this.parent = parent;
        }

        get name() {
          return linkClass(
            "moaclab-studios-all",
            `${this.parent.url}/subcategories`
          );
        }

        get classNames() {
          return linkClass(
            "moaclab-studios-all",
            `${this.parent.url}/subcategories`
          );
        }

        get href() {
          return getURL(`${this.parent.url}/subcategories`);
        }

        get title() {
          return i18n(themePrefix("studios_all"));
        }

        get text() {
          return i18n(themePrefix("studios_all"));
        }

        get prefixType() {
          return "icon";
        }

        get prefixValue() {
          return "table-cells-large";
        }
      }

      return class StudiosSection extends BaseCustomSidebarSection {
        // Studio ids ordered by their most recently bumped topic.
        @tracked recentIds = null;
        loading = false;

        get parent() {
          return site.categories?.find(
            (category) => category.id === parentId()
          );
        }

        get children() {
          return (site.categories || []).filter(
            (category) => category.parent_category_id === parentId()
          );
        }

        loadActivity() {
          if (this.loading || this.recentIds || !this.parent) {
            return;
          }
          this.loading = true;
          const url = `${this.parent.url}/l/latest.json`;
          const childIds = new Set(this.children.map((c) => c.id));

          // Deferred so the tracked update never lands inside a render.
          Promise.resolve().then(async () => {
            const ids = [];
            try {
              for (let page = 0; page < ACTIVITY_PAGES; page++) {
                const result = await ajax(url, { data: { page } });
                const topics = result?.topic_list?.topics || [];
                topics.forEach(({ category_id }) => {
                  if (childIds.has(category_id) && !ids.includes(category_id)) {
                    ids.push(category_id);
                  }
                });
                if (
                  ids.length >= limit() ||
                  !result?.topic_list?.more_topics_url
                ) {
                  break;
                }
              }
            } catch {
              // Fall back to the category order below.
            }
            this.recentIds = ids;
          });
        }

        get studios() {
          this.loadActivity();
          const recent = this.recentIds || [];
          const rank = (category) => {
            const index = recent.indexOf(category.id);
            return index === -1 ? recent.length : index;
          };
          return this.children
            .map((category, index) => ({ category, index }))
            .sort(
              (a, b) => rank(a.category) - rank(b.category) || a.index - b.index
            )
            .map(({ category }) => category);
        }

        get name() {
          return "moaclab-studios";
        }

        get title() {
          return i18n(themePrefix("studios_title"));
        }

        get text() {
          return i18n(themePrefix("studios_title"));
        }

        get displaySection() {
          return !!this.parent && this.children.length > 0;
        }

        get links() {
          const parent = this.parent;
          if (!parent) {
            return [];
          }
          return [
            new AllStudiosLink(parent),
            ...this.studios
              .slice(0, limit())
              .map((category) => new StudioLink(category)),
          ];
        }
      };
    }
  );
});
