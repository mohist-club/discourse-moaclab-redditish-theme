import { tracked } from "@glimmer/tracking";
import { get } from "@ember/object";
import { apiInitializer } from "discourse/lib/api";
import getURL from "discourse/lib/get-url";
import { NotificationLevels } from "discourse/lib/notification-levels";
import { i18n } from "discourse-i18n";
import StudioStar from "../components/studio-star";
import StudiosToggle from "../components/studios-toggle";

function isFollowed(category) {
  return (
    Number(get(category, "notification_level")) >= NotificationLevels.WATCHING
  );
}

export default apiInitializer((api) => {
  if (!settings.sidebar_studios_enabled) {
    return;
  }

  const site = api.container.lookup("service:site");
  const parentId = () => Number(settings.sidebar_studios_category_id);
  const limit = () => Number(settings.sidebar_studios_count) || 10;

  api.addSidebarSection(
    (BaseCustomSidebarSection, BaseCustomSidebarSectionLink) => {
      class StudioLink extends BaseCustomSidebarSectionLink {
        constructor(category, section) {
          super(...arguments);
          this.category = category;
          this.section = section;
        }

        get name() {
          return `moaclab-studio-${this.category.id}`;
        }

        get classNames() {
          return "moaclab-studio-link";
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

        get suffixComponent() {
          return this.section.canFollow ? StudioStar : null;
        }

        get suffixArgs() {
          return {
            category: this.category,
            isFollowed,
            onChange: () => this.section.refresh(),
          };
        }
      }

      class AllStudiosLink extends BaseCustomSidebarSectionLink {
        constructor(parent) {
          super(...arguments);
          this.parent = parent;
        }

        get name() {
          return "moaclab-studios-all";
        }

        get classNames() {
          return "moaclab-studios-all";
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

      class ToggleLink extends BaseCustomSidebarSectionLink {
        constructor(section, parent) {
          super(...arguments);
          this.section = section;
          this.parent = parent;
        }

        get name() {
          return "moaclab-studios-more";
        }

        get classNames() {
          return "moaclab-studios-more";
        }

        get href() {
          return getURL(`${this.parent.url}/subcategories`);
        }

        get label() {
          return this.section.expanded
            ? i18n(themePrefix("studios_show_less"))
            : i18n(themePrefix("studios_show_all"), {
                count: this.section.studios.length,
              });
        }

        get title() {
          return this.label;
        }

        get text() {
          return "";
        }

        get contentComponent() {
          return StudiosToggle;
        }

        get contentComponentArgs() {
          return {
            label: this.label,
            expanded: this.section.expanded,
            onToggle: () => this.section.toggleExpanded(),
          };
        }
      }

      return class StudiosSection extends BaseCustomSidebarSection {
        @tracked expanded = false;
        @tracked version = 0;

        get parent() {
          return site.categories?.find(
            (category) => category.id === parentId()
          );
        }

        get canFollow() {
          return !!api.getCurrentUser();
        }

        get studios() {
          // Read `version` so a star toggle re-sorts the list.
          this.version;
          const studios = (site.categories || []).filter(
            (category) => category.parent_category_id === parentId()
          );
          return studios
            .map((category, index) => ({ category, index }))
            .sort(
              (a, b) =>
                Number(isFollowed(b.category)) -
                  Number(isFollowed(a.category)) || a.index - b.index
            )
            .map(({ category }) => category);
        }

        refresh() {
          this.version++;
        }

        toggleExpanded() {
          this.expanded = !this.expanded;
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
          return !!this.parent && this.studios.length > 0;
        }

        get links() {
          const parent = this.parent;
          if (!parent) {
            return [];
          }
          const studios = this.studios;
          const max = limit();
          const shown = this.expanded ? studios : studios.slice(0, max);
          const links = [
            new AllStudiosLink(parent),
            ...shown.map((category) => new StudioLink(category, this)),
          ];
          if (studios.length > max) {
            links.push(new ToggleLink(this, parent));
          }
          return links;
        }
      };
    }
  );
});
