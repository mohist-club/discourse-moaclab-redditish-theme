import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import icon from "discourse/helpers/d-icon";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { NotificationLevels } from "discourse/lib/notification-levels";
import { i18n } from "discourse-i18n";

// Rendered as the sidebar link suffix, so it sits inside the link: stop the
// click before it navigates. Following = the native "Watching" level.
export default class StudioStar extends Component {
  @tracked saving = false;

  get followed() {
    return this.args.isFollowed?.(this.args.category);
  }

  get label() {
    return i18n(
      themePrefix(this.followed ? "studios_unfollow" : "studios_follow"),
      { name: this.args.category.name }
    );
  }

  @action
  async toggle(event) {
    event.preventDefault();
    event.stopPropagation();
    if (this.saving) {
      return;
    }
    this.saving = true;
    try {
      await this.args.category.setNotification(
        this.followed ? NotificationLevels.REGULAR : NotificationLevels.WATCHING
      );
      this.args.onChange?.();
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.saving = false;
    }
  }

  <template>
    <button
      type="button"
      class="moaclab-studio-star {{if this.followed 'is-followed'}}"
      title={{this.label}}
      aria-label={{this.label}}
      aria-pressed={{if this.followed "true" "false"}}
      disabled={{this.saving}}
      {{on "click" this.toggle}}
    >
      {{icon (if this.followed "star" "far-star")}}
    </button>
  </template>
}
