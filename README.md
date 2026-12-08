# Moaclab Redditish

Moaclab 的 Discourse Reddit 风格主题，基于官方 `discourse-redditish-theme` 创建。

## 安装

在 Discourse 后台打开：

**管理 → 自定义 → 主题 → 安装 → 从 Git 仓库安装**

使用仓库地址：

```text
https://github.com/mohist-club/discourse-moaclab-redditish-theme.git
```

## 来源

- Upstream: https://github.com/discourse/discourse-redditish-theme
- Meta topic: https://meta.discourse.org/t/-/269466

版本 / Version：`1.18.4`

## 1.18.4

- 客户端：/typing 等工具页也显示顶部栏和当前标签（之前被工具页隐藏 #main-outlet 其他子元素的样式一起藏掉了）。/ Client: the top bar and current tab also show on /typing and other tool pages.

## 1.18.3

- 类别页和标签页头部的通知铃铛改用 Discourse 新的 `CategoryNotificationsTracking` / `TagNotificationsTracking`，不再渲染已退役的 select-kit 通知按钮，消除后台「discourse.select-kit-rollout.legacy-render」弃用通知。外观不变：类别页仍是 40px 圆形图标按钮，标签页 36px。/ Category and tag hero notification bells use core's NotificationsTracking components instead of the retired select-kit notification buttons, clearing the `discourse.select-kit-rollout.legacy-render` admin notice.

## 1.18.2

- 类别页右栏「关于」卡片下方显示社区链接：官网（带域名）、Discord、QQ 群（群号点一下复制，填加群链接则直接打开），整行胶囊样式，新标签打开。数据来自 discourse-moaclab-tools 1.13.0 的类别字段，在类别设置 →「社区链接」里填；没填的不显示，只认 http(s) 网址。图标设置 `svg_icons` 默认值加了 `globe`、`fab-discord`、`fab-qq`、`copy`。/ The category sidebar shows community links (website, Discord, QQ group with copy) from the category fields added in discourse-moaclab-tools 1.13.0.

## 1.18.1

- 网页顶栏右侧「+ 发帖」在桌面宽度下默认带浅灰底色，悬停加深；手机宽度仍是透明圆形图标。/ The web header's "+ Create" has a filled pill by default at desktop width.
- 客户端「新建话题」和导航行一致：同样的右边界（预留同样的滚动条位置）、常规字重和侧栏文字色。/ Client New topic lines up with and looks like the sidebar rows.

## 1.18.0

- 首页横幅改成标签驱动：给话题打「首页推荐」标签就自动进轮播（标签名、张数、排序可在设置里改），话题关闭或存档后自动下架；原「首页 GB 作品」列表保留为手动置顶，排在最前。标题前缀【GB】【IC】变成角标，副行显示浏览数和类别；横幅文案移入 locales。/ Homepage banner is now tag-driven: tag a topic to feature it, closing the topic removes it; the old list stays as pinned slides. Title prefixes become badges, and banner copy is localized.

## 1.17.5

- 客户端：侧栏 224px 在 /latest 等列表页也生效（之前被网页主题的 248px 覆盖）。/ Client: the 224px sidebar now also applies on /latest and other list pages.

## 1.17.4

- 客户端：侧栏宽 224；玻璃上的选中行和当前标签改成浅色凸起胶囊（白 72% + 细阴影，文字加粗），无材质时为淡灰；修复 /latest 等页面内容区顶部留白被覆盖、横幅压在顶栏下的问题（留白 64px）；Windows 窗口按钮和 52px 顶栏同高。/ Client: 224px sidebar, light raised selection on the glass, content no longer under the bar on /latest, Windows caption buttons as tall as the bar.

## 1.17.3

- 客户端：顶部栏改成玻璃（透出系统玻璃材质，内容滚到下面时模糊透出），内容区的横幅和信息流从栏下方开始、不被压住；侧栏选中行、标签、「新建话题」的选中和悬停改成中性半透明灰，在玻璃上不再发蓝；「发帖」改名「新建话题」，形状和侧栏行一致。/ Client: glass top bar over the system material, content starts below it; neutral see-through selection for rows, tabs and New topic; "发帖" renamed "新建话题".

## 1.17.2

- 客户端整体对齐网页版：内容区底色改成网页的白底（之前两侧透出玻璃显成灰色），只有侧栏透出液态玻璃；「发帖」改成网页顶栏「+ 发帖」的样式（透明底、20px 图标、悬停浅灰胶囊），图标对齐导航行；选中行和网页一样是浅灰圆角块；侧栏底部去掉白色渐隐和底色，只留一条细线；未选中的标签悬停有浅底；不再显示管理员的性能计时。/ Client matches the web theme: white content backdrop with glass only behind the sidebar, the web header's Create style, the same selected row, no white fade at the sidebar foot, tab hover, no admin profiler timings.

## 1.17.1

- 客户端按 Wayne 反馈收紧：顶部改成 52px 实底单条栏（之前是悬浮胶囊，滚动时盖在内容上），标签在左，通知、刷新和头像在右，头像不再带用户名；侧栏宽 240，字标 92px，「发帖」34px 高；侧栏通到窗口顶部；管理员的性能计时（mini profiler）移到右下角。/ Client, tightened after feedback: a solid 52px top bar instead of floating capsules, avatar-only account, 240px sidebar with a smaller wordmark and Create button, sidebar to the window top, admin mini profiler at the bottom right.

## 1.17.0

- 桌面客户端模式（设置 `desktop_app_mode`，只在 Moaclab 客户端里生效）：不显示顶栏，侧栏从窗口顶部通到底，顶部有搜索（⌘K）、收起、字标和「发帖」；标签、通知、刷新和账户以胶囊悬浮在内容区上方；登录和注册以弹窗打开。客户端 0.2.0 起窗口铺了系统玻璃材质（macOS 26 液态玻璃、旧版 macOS 毛玻璃、Windows 11 Mica），侧栏透明透出玻璃，内容区保持不透明。标签、更新、通知等逻辑移植自 Instagram 主题（283）。浏览器访问不受影响。
- Desktop client mode (setting `desktop_app_mode`, only inside the Moaclab client): no header; the sidebar runs the full window height with Search (⌘K), Hide, the wordmark and Create at its top; tabs, notifications, reload and the account float as capsules over the content; log-in and sign-up open in a dialog. From client 0.2.0 the window sits on a system material (Liquid Glass on macOS 26, frosted glass on older macOS, Mica on Windows 11): the sidebar is transparent over it and the content stays opaque. Tab, update and notification logic is ported from the Instagram theme (283). Browsers are unaffected.

## 1.16.0

- 顶栏搜索框右侧显示快捷键提示（Mac 为 ⌘ K，其他系统为 Ctrl K），按下即聚焦搜索框；原生「/」照常可用。聚焦或输入后提示隐藏，手机端不显示，在编辑器里按 ⌘K/Ctrl K 仍是插入链接（设置 `header_search_shortcut`）。
- Header search shows a shortcut hint (⌘ K on Mac, Ctrl K elsewhere) that focuses the field; core "/" still works. The hint hides on focus or input and on mobile, and ⌘K/Ctrl K inside editors still inserts a link (setting `header_search_shortcut`).

## 1.15.0

- 顶栏文字字标换成新设计的「几何句点」版（正圆字碗、平切笔端、末尾轴体青 #25A7A3 句点），字标高 25px（升部顶到基线）。
- Header wordmark redrawn as the "geometric full stop" design (circular bowls, flat-cut terminals, a closing dot in switch teal #25A7A3), 25px from ascender to baseline.

## 1.14.1

- 搜索框里的站点图标放大到 28px 圆底、22px 图标；侧栏工作室列表里正在看的工作室（和「全部工作室」）有选中底色，与主导航一致。
- Larger site mark in the search box (28px circle, 22px logo); the studio being viewed (and "All studios") now gets the same selected fill as the main navigation.

## 1.14.0

- 顶栏 logo 按 Reddit 做法只显示 moaclab 文字字标，用键帽红 #F25F5F（设置 `header_wordmark`、`header_wordmark_color`）；后台上传的站点 logo 不变，仍用于邮件和分享。
- Header logo is now the text-only moaclab wordmark in keycap red #F25F5F (settings `header_wordmark`, `header_wordmark_color`); the uploaded site logo is untouched for email and sharing.

## 1.13.1

- 修正：搜索框未展开时隐藏右侧高级搜索按钮（原规则被 Header Search 组件覆盖）；品牌标固定 24px 不被压缩。
- Fix: hide the advanced-search button while the search is closed (the Header Search component's rule won before), and keep the brand mark at 24px.

## 1.13.0

- 顶栏搜索框按 Reddit 改版：浅灰实心胶囊、无描边，左侧圆形站点小图标（没有小图标时显示 13px 首字母），占位「搜索 Moaclab」居中；点开后白底加描边、文字左对齐，高级搜索按钮只在展开时出现。设置 `header_search_brand_mark`。
- Header search redesigned after Reddit: a solid grey borderless pill with the round small site logo (a 13px initial when none is set) and a centered "Search Moaclab" placeholder; white with a ring when open, advanced search only shown while open. Setting `header_search_brand_mark`.

## 1.12.2

- 侧边栏「工作室」与「更多」对换：顺序为主导航、管理员自建分区（如「更多」）、工作室。
- Studios now follows the admin-made sidebar sections (e.g. 更多): main links, custom sections, then Studios.

## 1.12.1

- 去掉「最新 / 热门 / 排行榜」标签栏下边线与第一张卡片之间的 20px 空白。
- Removed the 20px gap between the Latest / Hot / Top tab underline and the first feed card.

## 1.12.0

- 「工作室」分区移到侧边栏最上面（紧跟首页等主导航），按最近更新显示 10 个；去掉「显示全部」和星标收藏。
- 原生「类别」分区默认隐藏（设置 `sidebar_show_categories_section`）。
- 侧边栏预留滚动条位置，收起 / 展开分区时内容不再左右跳动；侧边栏和内容区各自滚动。
- Studios moves to the top of the sidebar, right after the main links, showing the 10 most recently active studios; Show all and the follow star are removed.
- The native Categories section is hidden by default (setting `sidebar_show_categories_section`).
- The sidebar reserves its scrollbar track so collapsing sections no longer shifts rows; sidebar and content scroll independently.

## 1.11.1

- 信息流卡片行距收紧调匀：上下内边距 12px，头部、标题、图片、按钮之间统一 8px；标题行高 24px，按钮高度 36px。
- Tighter, even feed card spacing: 12px top and bottom padding, a uniform 8px between header, title, image and actions; 24px title line height and 36px action pills.
- 侧边栏细节：分区标题去掉管理员才看到的地球图标，悬停不再出现灰底块，「编辑 / 更多」按钮只在悬停时出现；所有分区统一用上下箭头（展开向上、收起向下），不再混用「>」；类别里的 emoji 图标（活动、管理人员等）改画成同风格的线性图标；分隔线和行同宽对齐。
- Sidebar details: no admin globe on section headers, no grey block on header hover, edit/more buttons only on hover; one chevron style for every section; category emoji drawn as matching line icons; dividers aligned with rows.

## 1.11.0

- 左侧边栏按参考图细化：分区之间用内缩分隔线，分区标题改为大写、加字距的灰色小字，选中行用浅灰圆角底；工作室列表头像 32px，「全部工作室」和「显示全部」与名称对齐，星标改为灰色描边、关注后为深色。
- 顶部菜单栏右侧新增「发帖」按钮（设置 `header_create_topic_button`），未登录用户点击弹出登录；手机端只显示加号。
- 首页右侧去掉「欢迎 / 新建话题」模块，只保留最近话题和排行榜。
- Sidebar polish after the reference: inset dividers between sections, uppercase letter-spaced section headers, light grey rounded active row, 32px studio logos with aligned "All studios" and "Show all" rows, muted outline stars.
- New header "Create" button (setting `header_create_topic_button`); guests are asked to log in, mobile shows the plus icon only.
- Removed the homepage right-column welcome / new topic card; recent topics and the leaderboard stay.

## 1.10.1

- 信息流按设计稿改为平铺：卡片去掉灰色圆角底，改为白底加 1px 分隔线；图片加细边框；「最新 / 热门 / 排行榜」改为下划线文字标签。
- The feed now matches the design: flat items separated by a 1px rule instead of grey rounded cards, a thin border on images, and underlined Latest / Hot / Top tabs.

## 1.10.0

- 信息流卡片改为社区信息流版式：开头是类别 logo、名称、作者、时间和「关注」，右上角「更多」菜单（复制链接、进入类别、查看作者）；标题加大，显示标签；底部胶囊按钮依次为点赞、评论、收藏、分享。
- Feed cards now lead with the category (logo, name, author, time, Follow) and a More menu (copy link, open category, view author); larger titles, visible tags, and a pill row of like, replies, bookmark and share.
- 左侧边栏新增「工作室」分区：列出「键盘/键帽」的子类别，圆形 logo、星标关注（原生「关注」级别），已关注的排在前面，默认显示 10 个，可展开全部。
- New Studios sidebar section listing the subcategories of Keyboards/Keycaps with round logos and a star that sets the native Watching level; followed studios come first, 10 shown by default with Show all.
- 新增设置 / New settings：`feed_card_community_header`、`feed_card_bookmark_button`、`sidebar_studios_enabled`、`sidebar_studios_category_id`、`sidebar_studios_count`。

## 1.9.11

- 信息流卡片图片按屏幕宽度加载缩略图（620px 与 1340px 两档），不再直接加载原图，减少流量、加快加载。
- Feed card images now load width-appropriate thumbnails (620px and 1340px) via `srcset` instead of the full original upload.
- 首页 GB 横幅改用帖子图片的 1.5x、2x 优化图，桌面端不再拉伸 690px 小图，画面更清晰。
- The homepage GB banner now uses the 1.5x and 2x optimized copies of the post image, so it is no longer a stretched 690px image on desktop.

## 1.9.10

- 移除话题筛选导航残留的卡片样式，修复鼠标悬停时出现整栏矩形边框的问题。
- Remove the legacy card styling from topic filter navigation, fixing the rectangular border appearing on hover.
- 保留主题的选中与悬停色块，以及原生最新、热门、排行榜和时间范围筛选交互。
- Preserve theme selection and hover treatments, native Latest/Hot/Top navigation, and the ranking period selector.

## 1.9.9

- 修复标签页关注提醒按钮的铃铛偏左问题，图标在圆形按钮内水平、垂直居中，保留原生通知菜单。
- Center the tag notification bell horizontally and vertically within its circular trigger while preserving the native notification menu.

## 1.9.8

- 标签页使用简洁页头，自动读取名称、简介及话题数，无需配置背景图。
- Tag pages use a compact header with the existing name, description, and topic count; no cover images or per-tag configuration are required.
- 新建话题、原生通知和收藏入口集中到标题区，更多菜单保留标签信息和有权限用户的编辑入口。
- Topic creation, native notifications, and sidebar bookmarks are grouped in the header; the more menu preserves tag information and permission-based editing.
- 标题区与帖子列表对齐，移动端操作换行；保留全站导航、类别页及 700px 信息流布局。
- The header aligns with the feed and wraps its actions on mobile, preserving site navigation, category pages, and the 700px feed layout.

## 1.9.7

- 首页 GB 展示横跨内容区及右栏，窄屏自适应单列布局。
- The homepage GB hero spans the feed and right sidebar, adapting to a single column on smaller screens.

## 1.9.6

- 移除首页 GB 轮播的左右箭头，保留底部圆点和自动切换。
- Removed the arrows from the homepage GB carousel; dot navigation and automatic rotation remain.
- 首页 GB 作品通过话题首帖图片展示，并可在主题设置中逐条管理。
- Homepage GB entries use the first image from their linked topics and can be managed individually in theme settings.

后续 GitHub 版本更新说明与提交信息使用中文和英文。 / Future GitHub release notes and commit messages should include both Chinese and English.

## 1.9.4

- 700px 卡片宽度覆盖话题底部的新话题、未读话题与推荐列表，窄屏保持自适应。
- 搜索、个人资料、用户目录、关于、类别目录、标签与群组导航移除内容区外框，悬停时也不恢复边框。
- 徽章、群组与类别项目使用浅色底区分，移除嵌套边框。
- 保留表单控件、按钮、正文引用和功能分隔线，不影响后台管理样式。

## 1.9.3

- 发布入口、筛选栏与帖子卡片统一左边缘，发布者头像采用一致的内边距。
- 桌面信息流宽度统一为 700px，窄屏自适应；类别横幅同步对齐内容与右栏。
- 顶部固定导航改用细分隔线，移除阴影，悬停时保留分隔线。
- 移除主题对发帖编辑器的边框、间距、工具栏、拖动条和手机布局覆盖，恢复原生样式。

## 1.9.2

- 首页仅将最近浏览与积分榜组合吸顶，欢迎区随页面正常滚动。
- 取消首页右栏的高度限制和内部滚动条，保持模块原位置和宽度。
- 类别页吸顶和小屏右栏隐藏行为不变。

## 1.9.1

- 首页信息流右栏沿用类别页的原位置吸顶，滚动时固定在页眉下方 16px。
- 欢迎区、最近浏览和积分榜保持原来的顺序和宽度，作为一个整体吸顶。
- 右栏过长时内部滚动，短桌面窗口也能访问底部模块；小屏仍隐藏右栏。

## 1.9.0

- 首页右栏增加社区积分榜，直接读取已有榜单的头像、用户名、积分和真实名次，保留并列排名。
- 仅在 `top_menu` 配置的默认首页路由显示，不在其他列表、类别、标签或话题详情页显示。
- `homepage_leaderboard_enabled`：显示开关，默认开启。
- `homepage_leaderboard_id`：榜单 ID，默认 `1`，对应 `/leaderboard/1`。
- `homepage_leaderboard_count`：展示人数，默认 `5`，范围 `1–10`。
- 沿用榜单默认周期，不伪造周榜或类别榜；底部链接进入完整榜单。
- 数据在内存中按账号和榜单缓存 5 分钟，不写入本地持久存储；空榜、权限不足、未安装积分榜功能或请求失败时隐藏模块。
- 小屏沿用主题原本的右栏隐藏规则，不额外挤压主内容。

## 1.8.1

- 侧栏导航左右留白，选中和悬停底色统一为四角圆角。
- 工具、类别、标签、频道等带标题的分组增加细分割线。
- 折叠箭头固定在整行最右侧，编辑和更多按钮位于其左侧，不再改变箭头位置。
- 保留原生分组折叠、编辑权限、键盘焦点及移动端抽屉交互。

## 1.8.0

- 类别右栏从原位置吸顶，不再限制屏幕高度；长内容可在右栏滚动。
- 子类别优先显示维护的 Logo，支持明暗模式图片，没有 Logo 时沿用原生图标。
- 导航上方发布栏只在配置的首页列表显示，类别和标签页不再重复出现。
- 顶部搜索改为透明底细边框，保留单层聚焦高亮。
- 修正原生 clearfix 导致收起态竖线高度为零的问题，并提高层级，避免被页面背景遮挡。
- 话题详情移除标题和正文外围边框，使用留白与浅色信息区，保留正文引用和代码块样式。

## 1.7.0

- 根据新的参考图，恢复桌面收起态的细竖线，32px 原生展开按钮仍在分割线上。
- 类别名称右侧显示原生发帖、通知、收藏与更多菜单，窄屏自动换行。
- 更多菜单使用 Discourse 原生浮层，提供类别介绍与 RSS 订阅入口。
- 桌面简介归入右栏浅灰介绍区，显示真实话题数、帖子数与公开状态；小屏保留页头简介。
- 侧栏分组标题、公开标记、折叠箭头与编辑按钮统一排版和悬停底色，保留原生权限与交互。

## 1.6.1

- 搜索聚焦只保留外层圆角高亮，移除内层原生方框，保留键盘焦点提示。
- 收起侧栏后不再绘制竖向分割线，原生展开按钮仍保留在左侧。
- 未维护背景图的类别横幅缩小为桌面 64px、手机 48px，已上传背景图仍使用 160px / 112px。

## 1.6.0

- 桌面侧栏收起后保留左侧窄边栏，原生展开按钮始终位于页眉下方，不再回到 Logo 旁边。
- 清理桌面 Logo 前的菜单占位，展开和收起时保持 16px 左边距。
- 原生与旧版页眉搜索同时存在时优先显示原生搜索；旧版单独启用时仍保留，统一输入框与搜索结果面板样式。
- 右侧子类别采用整行悬停、统一图标容器和紧凑排版，长名称自然换行，保留原生导航。
- 保留手机端原生搜索入口、抽屉与遮罩交互。

## 1.5.0

- 普通导航图标默认使用随主题打包的 Lucide 线框图标；选中后恢复原生实心图标，无需脚本替换 DOM。
- 品牌图标、上传图片、表情及未映射的自定义图标保留原样，不影响类别页头或帖子工具栏。
- 侧栏宽 248px，导航行高 40px、图标 20px，选中浅灰底贴左并保留右侧圆角，文字不再额外加粗。
- 桌面原生收起按钮移到侧栏边界，尺寸 32px；收起后回到页眉，支持再次展开。
- 手机抽屉同步窄宽度和选中样式，保留原生遮罩、分组折叠，补上调用原生关闭动作的 Esc 快捷键和焦点恢复。

图标素材来自 lucide-static 0.468.0，许可保留于 `assets/sidebar/LICENSE`。

## 1.4.0

- 类别页改为社区横幅、重叠头像、名称与简介，不再因上传 Logo 隐藏名称。
- 直接读取类别维护的背景图与 Logo，并使用原生明暗模式图片组件。
- 无 Logo 时显示类别表情或图标，再回退到名称首字；无背景图时使用类别色浅色横幅。
- 类别页头最大宽度 1092px，横幅桌面高 160px、手机高 112px，不修改首页和标签页。

### 类别图片维护

在类别的编辑设置中维护 Logo、背景图片及可选的深色版本；类别图标或表情沿用现有设置。简介来自类别介绍。维护后重新进入类别页即可读取，无需在主题中填写图片地址，也不需要附加组件。建议背景图使用至少 1600 x 320px 的横图，主体居中；Logo 使用方形图片。横幅居中裁切，Logo 完整显示。

## 1.3.1

- 顶部原生菜单固定为 56px 高度，保留占位，滚动时不遮挡首屏内容。
- 桌面侧栏宽度 272px，恢复 1px 右侧分隔线，保留原生整栏收起和分组折叠。
- 导航行高 40px、字体 14px / 20px、图标 20px、图文间距 12px、水平内边距 16px。
- 上述为本主题明确固定的尺寸；Reddit 实时页面受验证限制，未声明全像素一致。

## 1.3.0

- 页眉工具使用圆形悬停、展开状态；搜索框支持聚焦反馈。
- 左侧导航采用整行点击区域、选中色块、右侧分组箭头，保留原生折叠与更多菜单。
- 移除帖子分割线、图片描边和侧栏分隔线，改用浅色背景与留白。
- 提供键盘焦点与减少动态效果偏好支持。

## 1.2.0

- 使用随主题托管的 Reddit Sans 可变字体和独立的浅色、深色视觉配色。
- 统一三栏布局、顶部搜索、导航、侧栏与信息流；保留原生交互。
- 原生页眉搜索可见时隐藏重复的欢迎搜索区。
- 16px 图片与悬停圆角，18px 标题，24px 头像，32px 操作按钮。
- 图片根据原始宽高比显示，控制极端比例；分享按钮使用轻量线框箭头。

字体：[Reddit Sans](https://github.com/reddit/redditsans)，SIL Open Font License。
图标：[Lucide](https://github.com/lucide-icons/lucide)，ISC License。
许可证随资源保留在 `assets/`。

## 1.1.0

- 756px 自适应内容流，白底、细分割线和浅色悬停背景。
- 头像和用户名，紧凑标题间距；图片完整显示，文字帖保留三行摘要。
- 线框图标、点赞数量、评论链接和原生分享弹窗。
- 调整右侧栏密度；保留主题原有搜索和配色方案适配。

# 首页社区 GB 展示

在主题设置中开启 `homepage_gb_enabled`，然后在 `homepage_gb_works` 逐条添加作品，填写名称和社区话题链接。列表顺序即轮播顺序；图片自动读取话题首帖中的第一张非表情图片。没有图片或话题不可访问时显示纯色背景。

话题链接需要指向本站。无效条目会被跳过；没有有效条目时不显示模块。多件作品每 6 秒切换，也可以手动切换；鼠标悬停、键盘焦点位于模块内或系统设置为减少动态效果时不会自动切换。该模块仅展示作品并链接到话题，不处理订单、付款或凭证。
