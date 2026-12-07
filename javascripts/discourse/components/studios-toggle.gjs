import { on } from "@ember/modifier";
import { action } from "@ember/object";
import Component from "@glimmer/component";

// Rendered as the link content: the button covers the whole row so the click
// expands the list instead of following the link's fallback URL.
export default class StudiosToggle extends Component {
  @action
  toggle(event) {
    event.preventDefault();
    event.stopPropagation();
    this.args.onToggle?.();
  }

  <template>
    <button
      type="button"
      class="moaclab-studios-toggle"
      aria-expanded={{if @expanded "true" "false"}}
      {{on "click" this.toggle}}
    >{{@label}}</button>
  </template>
}
