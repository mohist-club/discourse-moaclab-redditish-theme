# frozen_string_literal: true

RSpec.describe "Category community links", system: true do
  let!(:theme) { upload_theme }
  fab!(:category) { Fabricate(:category, name: "Keyboards") }
  fab!(:studio) { Fabricate(:category, parent_category: category, name: "Studio") }

  # discourse-moaclab-tools preloads these fields; the theme CI has no plugins,
  # so preload them here
  let(:link_fields) { %w[moaclab_website moaclab_discord moaclab_qq] }

  before do
    page.current_window.resize_to(1440, 900)
    link_fields.each { |f| Site.preloaded_category_custom_fields << f }
  end

  after { link_fields.each { |f| Site.preloaded_category_custom_fields.delete(f) } }

  it "shows the website, Discord and a copyable QQ group in the category sidebar" do
    studio.custom_fields["moaclab_website"] = "https://www.example.com/"
    studio.custom_fields["moaclab_discord"] = "https://discord.gg/example"
    studio.custom_fields["moaclab_qq"] = "123456789"
    studio.save_custom_fields
    Site.clear_cache

    visit("/c/#{category.slug}/#{studio.slug}/#{studio.id}")

    expect(page).to have_css(
      ".moaclab-category-link.-website[href='https://www.example.com/'][target='_blank']",
      text: "example.com",
    )
    expect(page).to have_css(".moaclab-category-link.-discord[href='https://discord.gg/example']")
    expect(page).to have_css("button.moaclab-category-link.-qq", text: "123456789")
  end

  it "links a QQ join link and ignores values that are not http(s) addresses" do
    studio.custom_fields["moaclab_website"] = "javascript:alert(1)"
    studio.custom_fields["moaclab_qq"] = "https://qm.qq.com/q/example"
    studio.save_custom_fields
    Site.clear_cache

    visit("/c/#{category.slug}/#{studio.slug}/#{studio.id}")

    expect(page).to have_css("a.moaclab-category-link.-qq[href='https://qm.qq.com/q/example']")
    expect(page).to have_no_css(".moaclab-category-link.-website")
  end

  it "shows nothing when the category has no links" do
    visit("/c/#{category.slug}/#{studio.slug}/#{studio.id}")

    expect(page).to have_css(".moaclab-category-about__name", text: studio.name)
    expect(page).to have_no_css(".moaclab-category-links")
  end
end
