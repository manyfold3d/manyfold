# frozen_string_literal: true

class Components::Card < Components::Base
  include Phlex::Rails::Helpers::LinkTo

  register_value_helper :policy_scope

  def initialize(title:, variant: :secondary)
    @title = title
    @variant = variant
  end

  def view_template
    div class: "card border-#{@variant}  mb-4" do
      div(class: "card-header bg-#{@variant} text-bg-#{@variant}") { @title }
      div(class: "card-body") do
        yield
      end
    end
  end
end
