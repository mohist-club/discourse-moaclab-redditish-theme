import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { get } from "@ember/helper";
import { on } from "@ember/modifier";
import { action, get as emberGet } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { htmlSafe } from "@ember/template";
import ShareTopicModal from "discourse/components/modal/share-topic";
import DMenu from "discourse/float-kit/components/d-menu";
import PluginOutlet from "discourse/components/plugin-outlet";
import TopicExcerpt from "discourse/components/topic-list/topic-excerpt";
import TopicLink from "discourse/components/topic-list/topic-link";
import UnreadIndicator from "discourse/components/topic-list/unread-indicator";
import TopicPostBadges from "discourse/components/topic-post-badges";
import TopicStatus from "discourse/components/topic-status";
import avatar from "discourse/helpers/avatar";
import categoryLink from "discourse/helpers/category-link";
import icon from "discourse/helpers/d-icon";
import discourseTags from "discourse/helpers/discourse-tags";
import formatDate from "discourse/helpers/format-date";
import lazyHash from "discourse/helpers/lazy-hash";
import topicFeaturedLink from "discourse/helpers/topic-featured-link";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { deferAnonymousAction } from "discourse/lib/anonymous-action";
import getURL from "discourse/lib/get-url";
import { wantsNewWindow } from "discourse/lib/intercept-click";
import { NotificationLevels } from "discourse/lib/notification-levels";
import { clipboardCopy } from "discourse/lib/utilities";
import { i18n } from "discourse-i18n";

export default class Item extends Component {
  @service currentUser;
  @service modal;

  @tracked liked = false;
  @tracked likeCount;
  @tracked likePost;
  @tracked isTogglingLike = false;
  @tracked bookmarked;
  @tracked isTogglingBookmark = false;
  @tracked isFollowing = false;
  @tracked linkCopied = false;

  get topic() {
    return this.args.outletArgs.topic;
  }

  get category() {
    return this.topic.category;
  }

  // Show the category (studio) first, like a community feed, except where the
  // category is already the page context or the setting is turned off.
  get showCommunityHeader() {
    return (
      settings.feed_card_community_header &&
      this.category &&
      !this.args.outletArgs.hideCategory &&
      !this.topic.isPinnedUncategorized
    );
  }

  get categoryLogo() {
    const url = this.category?.uploaded_logo?.url;
    return url ? getURL(url) : null;
  }

  get categoryInitial() {
    return Array.from(this.category?.name?.trim() || "?")[0];
  }

  get categoryFallbackStyle() {
    const color = this.category?.color;
    return htmlSafe(
      /^[0-9a-f]{3}([0-9a-f]{3})?$/i.test(color || "")
        ? `background-color: #${color}`
        : ""
    );
  }

  get author() {
    return emberGet(this.args.outletArgs, "topic.posters.0.user");
  }

  get canFollowCategory() {
    if (!this.currentUser || !this.category || this.isFollowing) {
      return false;
    }
    return (
      Number(emberGet(this.category, "notification_level")) <
      NotificationLevels.WATCHING
    );
  }

  get isBookmarked() {
    return this.bookmarked ?? !!this.topic.bookmarked;
  }

  showLogin() {
    getOwner(this).lookup("route:application").send("showLogin");
  }

  @action
  async followCategory(event) {
    event.stopPropagation();
    event.preventDefault();
    if (!this.currentUser) {
      return this.showLogin();
    }
    try {
      await this.category.setNotification(NotificationLevels.WATCHING);
      this.isFollowing = true;
    } catch (error) {
      popupAjaxError(error);
    }
  }

  @action
  async toggleBookmark(event) {
    event.stopPropagation();
    if (!this.currentUser) {
      return this.showLogin();
    }
    if (this.isTogglingBookmark) {
      return;
    }
    this.isTogglingBookmark = true;
    const wasBookmarked = this.isBookmarked;
    try {
      if (wasBookmarked) {
        await ajax(`/t/${this.topic.id}/remove_bookmarks`, { type: "PUT" });
      } else {
        await ajax("/bookmarks.json", {
          type: "POST",
          data: { bookmarkable_id: this.topic.id, bookmarkable_type: "Topic" },
        });
      }
      this.bookmarked = !wasBookmarked;
      this.topic.set?.("bookmarked", !wasBookmarked);
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.isTogglingBookmark = false;
    }
  }

  @action
  async copyLink() {
    await clipboardCopy(
      new URL(getURL(this.topic.url), window.location.origin).href
    );
    this.linkCopied = true;
  }

  @action
  resetMenu() {
    this.linkCopied = false;
  }

  get imageRatioStyle() {
    const thumbnail = this.args.outletArgs.topic.thumbnails?.[0];
    const ratio = Number(thumbnail?.width) / Number(thumbnail?.height);
    const safeRatio = Number.isFinite(ratio) && ratio > 0 ? ratio : 4 / 3;
    return `--moaclab-image-ratio: ${Math.min(2, Math.max(1, safeRatio))}`;
  }

  // Thumbnails come from core: the original first, then the sizes requested
  // by `topic_thumbnail_sizes` in about.json once they have been generated.
  get thumbnailCandidates() {
    const thumbnails = this.args.outletArgs.topic.thumbnails || [];
    const seen = new Set();
    return thumbnails
      .filter((thumbnail) => thumbnail?.url && Number(thumbnail.width) > 0)
      .sort((a, b) => Number(a.width) - Number(b.width))
      .filter((thumbnail) => {
        const width = Number(thumbnail.width);
        if (seen.has(width)) {
          return false;
        }
        seen.add(width);
        return true;
      });
  }

  get imageSrcset() {
    const candidates = this.thumbnailCandidates;
    if (candidates.length < 2) {
      return null;
    }
    return candidates
      .map((thumbnail) => `${thumbnail.url} ${Number(thumbnail.width)}w`)
      .join(", ");
  }

  get imageSrc() {
    const candidates = this.thumbnailCandidates;
    const fallback = this.args.outletArgs.topic.thumbnails?.[0];
    return (
      candidates.find((thumbnail) => Number(thumbnail.width) >= 620)?.url ||
      candidates.at(-1)?.url ||
      fallback?.url
    );
  }

  get newDotText() {
    return this.currentUser?.trust_level > 0
      ? ""
      : i18n("filters.new.lower_title");
  }

  @action
  onTitleFocus(event) {
    event.target.closest(".topic-list-item").classList.add("selected");
  }

  @action
  onTitleBlur(event) {
    event.target.closest(".topic-list-item").classList.remove("selected");
  }

  @action
  openTopic(event) {
    if (event.target.closest("a:not(.raw-link), button, .badge-wrapper")) {
      return;
    }

    const { navigateToTopic, topic } = this.args.outletArgs;

    if (wantsNewWindow(event)) {
      window.open(topic.lastUnreadUrl, "_blank");
    } else {
      navigateToTopic(topic, topic.lastUnreadUrl);
    }
  }

  @action
  share(event) {
    event.stopPropagation();
    this.modal.show(ShareTopicModal, {
      model: { topic: this.args.outletArgs.topic },
    });
  }

  get topicLikeCount() {
    return this.likeCount ?? this.args.outletArgs.topic.like_count ?? 0;
  }

  get canToggleLike() {
    if (!this.currentUser) {
      return !this.args.outletArgs.topic.archived;
    }

    return this.likePost ? this.likePost.canToggleLike : true;
  }

  get likeDisabled() {
    return this.isTogglingLike || !this.canToggleLike;
  }

  @action
  async toggleLike(event) {
    event.stopPropagation();

    if (this.isTogglingLike || !this.canToggleLike) {
      return;
    }

    this.isTogglingLike = true;

    try {
      const topic = this.args.outletArgs.topic;
      const post = this.likePost ?? (await topic.firstPost());
      this.likePost = post;
      this.liked = post.liked;

      if (!this.currentUser) {
        await deferAnonymousAction(this, "like_post", { post_id: post.id });
        return;
      }

      if (!post.canToggleLike) {
        return;
      }

      const wasLiked = post.liked;
      await post.likeAction.togglePromise(post);
      this.liked = post.liked;

      if (wasLiked !== post.liked) {
        this.likeCount = Math.max(
          0,
          Number(this.topicLikeCount) + (post.liked ? 1 : -1)
        );
      }
    } finally {
      this.isTogglingLike = false;
    }
  }

  <template>
    {{! template-lint-disable no-invalid-interactive }}
    <div
      {{on "click" this.openTopic}}
      class="custom-topic-layout moaclab-feed-item"
    >
      {{#if this.showCommunityHeader}}
        <div class="custom-topic-layout_meta moaclab-feed-community">
          <a
            class="moaclab-feed-community__link"
            href={{this.category.url}}
            data-category-id={{this.category.id}}
          >
            {{#if this.categoryLogo}}
              <img
                class="moaclab-feed-community__logo"
                src={{this.categoryLogo}}
                alt=""
                loading="lazy"
                width="32"
                height="32"
              />
            {{else}}
              <span
                class="moaclab-feed-community__logo moaclab-feed-community__logo--fallback"
                style={{this.categoryFallbackStyle}}
                aria-hidden="true"
              >{{this.categoryInitial}}</span>
            {{/if}}
            <span
              class="moaclab-feed-community__name"
            >{{this.category.name}}</span>
          </a>
          <span class="moaclab-feed-community__sub">
            {{#if this.author}}
              <span class="bullet-separator" aria-hidden="true">&bull;</span>
              <a
                class="moaclab-feed-community__author"
                data-user-card={{this.author.username}}
                href="/u/{{this.author.username}}"
              >{{this.author.username}}</a>
            {{/if}}
            <span class="bullet-separator" aria-hidden="true">&bull;</span>
            {{formatDate
              @outletArgs.topic.createdAt
              format="medium"
              noTitle="true"
              leaveAgo="true"
            }}
          </span>
          {{#if this.canFollowCategory}}
            <span class="bullet-separator" aria-hidden="true">&bull;</span>
            <button
              type="button"
              class="moaclab-feed-community__follow"
              {{on "click" this.followCategory}}
            >{{i18n (themePrefix "feed_follow")}}</button>
          {{/if}}
          <span class="moaclab-feed-community__spacer"></span>
          <DMenu
            class="btn-flat moaclab-feed-more"
            @icon="ellipsis"
            @title={{i18n "more"}}
            @identifier="moaclab-feed-more-menu"
            @onClose={{this.resetMenu}}
          >
            <:content>
              <div class="moaclab-feed-menu">
                <button type="button" {{on "click" this.copyLink}}>
                  {{icon (if this.linkCopied "check" "link")}}
                  {{if
                    this.linkCopied
                    (i18n (themePrefix "feed_link_copied"))
                    (i18n (themePrefix "feed_copy_link"))
                  }}
                </button>
                <a href={{this.category.url}}>
                  {{icon "far-folder-open"}}
                  {{i18n (themePrefix "feed_view_category")}}
                </a>
                {{#if this.author}}
                  <a href="/u/{{this.author.username}}">
                    {{icon "user"}}
                    {{i18n (themePrefix "feed_view_author")}}
                  </a>
                {{/if}}
              </div>
            </:content>
          </DMenu>
        </div>
      {{else}}
        <div class="custom-topic-layout_meta">
          <span class="custom-topic-layout_meta-posted">
            <a
              class="moaclab-feed-author"
              data-user-card={{get @outletArgs "topic.posters.0.user.username"}}
              href="/u/{{get @outletArgs 'topic.posters.0.user.username'}}"
            >
              {{avatar
                (get @outletArgs "topic.posters.0.user")
                imageSize="small"
              }}
              <span>{{get @outletArgs "topic.posters.0.user.username"}}</span>
            </a>
            <span class="bullet-separator" aria-hidden="true">&bull;</span>
            {{formatDate
              @outletArgs.topic.createdAt
              format="medium"
              noTitle="true"
              leaveAgo="true"
            }}
          </span>

          {{#unless @outletArgs.hideCategory}}
            {{#unless @outletArgs.topic.isPinnedUncategorized}}
              <PluginOutlet
                @name="topic-list-before-category"
                @outletArgs={{lazyHash topic=@outletArgs.topic}}
              />
              {{categoryLink @outletArgs.topic.category}}
            {{/unless}}
          {{/unless}}
        </div>

      {{/if}}

      <h2 class="link-top-line">
        <TopicStatus @topic={{@outletArgs.topic}} />

        <TopicLink
          {{on "focus" this.onTitleFocus}}
          {{on "blur" this.onTitleBlur}}
          @topic={{@outletArgs.topic}}
          class="raw-link raw-topic-link"
        />

        {{#if @outletArgs.topic.featured_link}}
          {{topicFeaturedLink @outletArgs.topic}}
        {{/if}}

        <PluginOutlet
          @name="topic-list-after-title"
          @outletArgs={{lazyHash topic=@outletArgs.topic}}
        />

        <UnreadIndicator @topic={{@outletArgs.topic}} />

        {{#if @outletArgs.showTopicPostBadges}}
          <TopicPostBadges
            @unreadPosts={{@outletArgs.topic.unread_posts}}
            @unseen={{@outletArgs.topic.unseen}}
            @newDotText={{this.newDotText}}
            @url={{@outletArgs.topic.lastUnreadUrl}}
          />
        {{/if}}
      </h2>

      <div class="link-bottom-line">
        {{discourseTags
          @outletArgs.topic
          mode="list"
          tagsForUser=@outletArgs.tagsForUser
        }}
      </div>

      {{#if @outletArgs.topic.thumbnails}}
        <div class="custom-topic-layout_image" style={{this.imageRatioStyle}}>
          <img
            alt={{@outletArgs.topic.title}}
            loading="lazy"
            decoding="async"
            height={{get @outletArgs "topic.thumbnails.0.height"}}
            width={{get @outletArgs "topic.thumbnails.0.width"}}
            src={{this.imageSrc}}
            srcset={{this.imageSrcset}}
            sizes="(max-width: 767px) 100vw, 700px"
          />
        </div>
      {{/if}}

      {{#unless @outletArgs.topic.thumbnails}}
        <div class="custom-topic-layout_excerpt">
          <TopicExcerpt @topic={{@outletArgs.topic}} />
        </div>
      {{/unless}}

      <div class="custom-topic-layout_bottom-bar">
        {{#if settings.show_like_count}}
          <button
            type="button"
            class="like-toggle {{if this.liked 'has-liked'}}"
            title={{i18n
              (if this.liked "post.controls.undo_like" "post.controls.like")
            }}
            aria-pressed={{this.liked}}
            disabled={{this.likeDisabled}}
            {{on "click" this.toggleLike}}
          >
            {{icon (if this.liked "d-liked" "d-unliked")}}
            {{this.topicLikeCount}}
            <span class="sr-only">
              {{i18n
                (if this.liked "post.controls.undo_like" "post.controls.like")
              }}
            </span>
          </button>
        {{/if}}

        <a
          class="reply-count"
          href={{@outletArgs.topic.lastUnreadUrl}}
          title={{i18n "replies"}}
        >
          {{icon "far-comment"}}
          {{@outletArgs.topic.replyCount}}
          <span class="sr-only">{{i18n "replies"}}</span>
        </a>

        {{#if settings.feed_card_bookmark_button}}
          <button
            type="button"
            class="bookmark-toggle {{if this.isBookmarked 'is-bookmarked'}}"
            title={{i18n
              (if
                this.isBookmarked "bookmarked.edit_bookmark" "bookmarked.title"
              )
            }}
            aria-pressed={{if this.isBookmarked "true" "false"}}
            disabled={{this.isTogglingBookmark}}
            {{on "click" this.toggleBookmark}}
          >
            {{icon (if this.isBookmarked "bookmark" "far-bookmark")}}
            <span class="sr-only">{{i18n "bookmarked.title"}}</span>
          </button>
        {{/if}}

        <button type="button" {{on "click" this.share}} class="share-toggle">
          <span class="moaclab-share-icon" aria-hidden="true"></span>
          {{i18n "post.quote_share"}}
        </button>
      </div>
    </div>
  </template>
}
