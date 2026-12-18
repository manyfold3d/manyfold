# frozen_string_literal: true

class Components::PageTitle < Components::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(title:, breadcrumbs: {}, heading: true)
    @title = title
    @breadcrumbs = breadcrumbs
    @heading = heading
  end

  def view_template
    content_for(:page_title) { @title }
    nav aria: {label: "breadcrumb"}, class: "border-bottom pt-1 pb-1" do
      ol class: "breadcrumb" do
        li class: "breadcrumb-item" do
          a(href: dashboard_path) { Icon icon: "house", label: t("application.navbar.home") }
        end
        @breadcrumbs.map do |text, path|
          li class: "breadcrumb-item" do
            a(href: path) { text }
          end
        end
        li(class: "breadcrumb-item active", aria: {current: "page"}) { @title }
      end
    end
    if @heading
      h1 do
        span { @title }
      end
    end
  end
end
