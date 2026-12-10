# frozen_string_literal: true

class Components::Card < Components::Base
  include Phlex::Rails::Helpers::LinkTo

  register_value_helper :policy_scope

  def initialize(title: nil, variant: :secondary, footer: nil)
    @title = title
    @variant = variant
    @footer = footer
  end

  def view_template
    div class: "card border-#{@variant}  mb-4" do
      div(class: "card-header bg-#{@variant} text-bg-#{@variant}") { @title } if @title.presence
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
