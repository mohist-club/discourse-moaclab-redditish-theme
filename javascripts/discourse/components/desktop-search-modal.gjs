import Component from "@glimmer/component";
import { service } from "@ember/service";
import DModal from "discourse/components/d-modal";
import SearchMenu from "discourse/components/search-menu";

// The desktop client's search dialog (sidebar search button, ⌘K / Ctrl K):
// Discourse's own search field and live results, centred over the page. It
// closes on Escape, a click outside, or when a result opens a page.
export default class DesktopSearchModal extends Component {
  @service router;

  closeOnNavigate = () => {
    this.args.closeModal();
  };

  constructor() {
    super(...arguments);
    this.router.on("routeWillChange", this.closeOnNavigate);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off("routeWillChange", this.closeOnNavigate);
  }

  <template>
    <DModal
      @closeModal={{@closeModal}}
      @hideHeader={{true}}
      class="rd-search-modal"
    >
      <:body>
        <SearchMenu
          @location="moaclab-desktop"
          @searchInputId="rd-app-search-term"
          @autofocusInput={{true}}
          @onClose={{@closeModal}}
        />
      </:body>
    </DModal>
  </template>
}
