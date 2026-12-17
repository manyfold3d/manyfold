# frozen_string_literal: true

class Components::Card < Components::Base
  include Phlex::Rails::Helpers::LinkTo
  include Phlex::Rails::Helpers::ClassNames

  register_value_helper :policy_scope

  def initialize(title: nil, variant: :secondary, footer: nil, heading_level: 2, id: nil, skip_link: nil, data: nil, collapse: nil)
    @title = title
    @variant = variant
    @footer = footer
    @heading_level = heading_level
    @id = id || "card-#{SecureRandom.hex(4)}"
    @skip_link = skip_link
    @data = data
    @collapse = collapse
  end

  def view_template
    div id: @id, class: class_names("card", "card-component", "border-#{@variant}", "mb-4", {"skip-link-container": @skip_link.present?}), data: @data do
      if @title.present?
        div(class: "card-header bg-#{@variant} text-bg-#{@variant}") do
          send(:"h#{@heading_level}") { @title }
        end
      end
      SkipLink(target: @skip_link[:target], text: @skip_link[:text]) if @skip_link
      div(class: "card-body") do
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
