import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import icon from "discourse/helpers/d-icon";
import Composer from "discourse/models/composer";
import { i18n } from "discourse-i18n";

export default class HeaderCreateTopic extends Component {
  @service composer;
  @service currentUser;
  @service router;

  get visible() {
    return !this.currentUser || this.currentUser.can_create_topic;
  }

  get category() {
    const attrs = this.router.currentRoute?.attributes;
    return attrs?.category?.id ? attrs.category : null;
  }

  @action
  createTopic() {
    if (!this.currentUser) {
      getOwner(this).lookup("route:application").send("showLogin");
      return;
    }

    this.composer.open({
      action: Composer.CREATE_TOPIC,
      draftKey: Composer.NEW_TOPIC_KEY,
      categoryId: this.category?.id,
    });
  }

  <template>
    {{#if this.visible}}
      <li class="moaclab-header-create">
        <button
          type="button"
          class="btn no-text moaclab-header-create__button"
          title={{i18n (themePrefix "header_create_topic")}}
          {{on "click" this.createTopic}}
        >
          {{icon "plus"}}
          <span class="moaclab-header-create__label">
            {{i18n (themePrefix "header_create_topic")}}
          </span>
        </button>
      </li>
    {{/if}}
  </template>
}
