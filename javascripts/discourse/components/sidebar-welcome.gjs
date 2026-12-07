import Component from "@glimmer/component";
import { service } from "@ember/service";
import SidebarLatestTopics from "./sidebar-latest-topics";
import SidebarLeaderboard from "./sidebar-leaderboard";

export default class SidebarWelcome extends Component {
  @service router;
  @service siteSettings;

  get isTopRoute() {
    const { currentRoute } = this.router;
    const topMenuRoutes = this.siteSettings.top_menu.split("|").filter(Boolean);
    return topMenuRoutes.includes(currentRoute.localName);
  }

  <template>
    {{#if this.isTopRoute}}
      <div class="moaclab-home-sidebar-sticky">
        <SidebarLatestTopics />
        <SidebarLeaderboard />
      </div>
    {{/if}}
  </template>
}
