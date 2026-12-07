# frozen_string_literal: true

RSpec.describe "Header search compatibility", system: true do
  let!(:theme) { upload_theme }
  fab!(:category) { Fabricate(:category, name: "Keyboard collections") }

  before do
    search_settings = { theme_id: theme.id, name: "search_experience", value: "search_field" }
    Themes::ThemeSiteSettingManager.call(
      guardian: Fabricate(:admin).guardian,
      params: search_settings,
    )
    page.current_window.resize_to(1440, 1000)
  end

  it "keeps one search field when a legacy connector is also installed" do
    visit("/c/#{category.slug}/#{category.id}")
    expect(page).to have_css("#header-search-input")

    search_style = page.evaluate_script(<<~JS)
      (() => {
        const input = document.querySelector('#header-search-input');
        const style = getComputedStyle(input.closest('.search-input-wrapper'));
        const mark = getComputedStyle(document.querySelector('.d-header .search-icon'), '::before');
        return { background: style.backgroundColor, border: style.borderTopWidth,
                 radius: style.borderTopLeftRadius, placeholder: input.placeholder,
                 align: getComputedStyle(input).textAlign, mark: mark.width,
                 advanced: getComputedStyle(document.querySelector('.d-header .show-advanced-search')).display };
      })()
    JS
    # Solid pill with the brand mark and a centered placeholder.
    expect(search_style["background"]).not_to eq("rgba(0, 0, 0, 0)")
    expect(search_style["border"]).to eq("0px")
    expect(search_style["radius"]).to eq("20px")
    expect(search_style["placeholder"]).to eq("Search Moaclab")
    expect(search_style["align"]).to eq("center")
    expect(search_style["mark"]).to eq("28px")
    expect(search_style["advanced"]).to eq("none")

    page.execute_script(<<~JS)
      const wrapper = document.querySelector('.d-header .contents > .floating-search-input-wrapper');
      const legacy = wrapper.cloneNode(true);
      legacy.querySelector('input').id = 'advanced-header-search-input';
      document.querySelector('.before-header-panel-outlet').append(legacy);
    JS

    expect(page).to have_css(".d-header input[type='search']", count: 1)
    expect(page).to have_no_css("#advanced-header-search-input")
    expect(
      page.evaluate_script(
        "document.querySelector('#header-search-input').getBoundingClientRect().height",
      ),
    ).to eq(40)

    fill_in("header-search-input", with: "keyboard")
    expect(page).to have_css(".search-menu-panel")
    expect(
      page.evaluate_script(
        "getComputedStyle(document.querySelector('#header-search-input').parentElement).outlineStyle",
      ),
    ).to eq("none")
    expect(
      page.evaluate_script(
        "getComputedStyle(document.querySelector('#header-search-input')).outlineStyle",
      ),
    ).to eq("none")
    expect(
      page.evaluate_script(
        "getComputedStyle(document.querySelector('#header-search-input').closest('.search-input-wrapper')).boxShadow",
      ),
    ).not_to eq("none")

    page.execute_script(
      "document.querySelector('.d-header .contents > .floating-search-input-wrapper').remove()",
    )
    expect(page).to have_css("#advanced-header-search-input")
  end

  it "keeps the search inside the viewport on narrow desktop screens" do
    page.current_window.resize_to(1024, 900)
    visit("/c/#{category.slug}/#{category.id}")
    expect(page).to have_css("#header-search-input")
    expect(page.evaluate_script("document.documentElement.scrollWidth <= innerWidth")).to eq(true)
    expect(
      page.evaluate_script(
        "document.querySelector('#header-search-input').getBoundingClientRect().width",
      ),
    ).to be > 100
  end

  it "shows the header logo as the brand-colored text wordmark" do
    SiteSetting.logo = Fabricate(:upload)
    visit("/latest")
    expect(page).to have_css(".d-header img#site-logo", visible: :all)

    logo = page.evaluate_script(<<~JS)
      (() => {
        const img = document.querySelector('.d-header img#site-logo');
        const link = getComputedStyle(img.closest('a'), '::before');
        return { opacity: getComputedStyle(img).opacity, height: getComputedStyle(img).height,
                 color: link.backgroundColor, mask: link.maskImage,
                 dot: getComputedStyle(img.closest('a'), '::after').backgroundColor };
      })()
    JS
    expect(logo["opacity"]).to eq("0")
    expect(logo["height"]).to eq("25px")
    expect(logo["color"]).to eq("rgb(242, 95, 95)")
    expect(logo["mask"]).to start_with("url(")
    expect(logo["dot"]).to eq("rgb(37, 167, 163)")
  end

  it "separates the fixed header with a line instead of a shadow" do
    visit("/c/#{category.slug}/#{category.id}")
    find(".d-header").hover

    appearance = page.evaluate_script(<<~JS)
      (() => {
        const style = getComputedStyle(document.querySelector('.d-header'));
        return { border: style.borderBottomWidth, borderStyle: style.borderBottomStyle,
                 shadow: style.boxShadow, position: style.position };
      })()
    JS
    expect(appearance["border"]).to eq("1px")
    expect(appearance["borderStyle"]).to eq("solid")
    expect(appearance["shadow"]).to eq("none")
    expect(appearance["position"]).to eq("fixed")
  end

  it "shows a shortcut hint and focuses the search with Ctrl K" do
    SiteSetting.chat_enabled = false if SiteSetting.respond_to?(:chat_enabled=)
    visit("/c/#{category.slug}/#{category.id}")
    expect(page).to have_css("#header-search-input")

    hint = <<~JS
      getComputedStyle(document.querySelector('#header-search-input').closest('.search-input'), '::after')
    JS
    expect(page.evaluate_script("#{hint.strip}.content")).to eq('"Ctrl K"')
    expect(page.evaluate_script("#{hint.strip}.display")).not_to eq("none")

    find("body").send_keys([:control, "k"])
    expect(page).to have_css("#header-search-input:focus")
    expect(page.evaluate_script("#{hint.strip}.display")).to eq("none")
  end
end
