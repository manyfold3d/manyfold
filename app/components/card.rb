# frozen_string_literal: true

class Components::Card < Components::Base
  include Phlex::Rails::Helpers::LinkTo
  include Phlex::Rails::Helpers::ClassNames

  register_value_helper :policy_scope

  def initialize(title: nil, variant: :secondary, footer: nil, header: nil, heading_level: 2, id: nil, skip_link: nil, data: nil, collapse: nil, class_name: nil)
    @title = title
    @variant = variant
    @footer = footer
    @header = header
    @heading_level = heading_level
    @id = id || "card-#{SecureRandom.hex(4)}"
    @skip_link = skip_link
    @data = data
    @collapse = collapse
    @class_name = class_name
  end

  def view_template
    div id: @id, class: class_names("card", "card-component", "border-#{@variant}", "mb-4", @class_name, {"skip-link-container": @skip_link.present?}), data: @data do
      if @header
        @header.call
      end
      if @title.present?
        div(class: "card-header bg-#{@variant} text-bg-#{@variant}") do
          if @collapse.present?
            span class: "float-end d-#{@collapse}-none" do
              Icon(icon: "arrows-expand", label: t("general.expand"))
            end
          end
          send(:"h#{@heading_level}") { @title.try(:call) || @title }
          if @collapse.present?
            a(
              href: nil,
              class: "link-unstyled stretched-link d-#{@collapse}-none",
              "data-bs-toggle": "collapse",
              "data-bs-target": "##{@id}-collapse",
              "aria-expanded": false,
              "aria-controls": "#{@id}-collapse"
            )
          end
        end
      end
      SkipLink(target: @skip_link[:target], text: @skip_link[:text]) if @skip_link
      div(class: class_names("card-body", {collapse: @collapse.present?, "d-#{@collapse}-block": @collapse.present?}), id: "#{@id}-collapse") do
        yield
      end
      if @footer
        div(class: "card-footer") do
          @footer.call
        end
      end
    end
  end
end
