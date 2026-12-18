# frozen_string_literal: true

class Components::ActorCard < Components::ModelCard
  def initialize(actor:)
    @actor = actor
  end

  def before_template
  end

  def view_template
    div class: "col mb-3" do
      Card(
        variant: nil,
        class_name: "h-100",
        footer: -> { actions },
        header: -> { PreviewFrame(object: @actor) },
        title: -> { title }
      ) do
        info_row
      end
    end
  end

  private

  def f3di_icon_for(concrete_type)
    case concrete_type
    when "Creator"
      "person"
    when "Collection"
      "collection"
    when "Model"
      "box"
    end
  end

  def title
    div class: "card-title" do
      icon = f3di_icon_for(@actor.extensions&.dig("f3di:concreteType"))
      icon ? Icon(icon: icon) : span(class: "text-success") { "⁂" }
      whitespace
      span { sanitize(@actor.name) }
    end
  end

  def actions
    div class: "row" do
      div class: "col" do
        FollowButton(follower: current_user, target: @actor)
        if !@actor.local? && @actor.extensions&.dig("f3di:concreteType").nil?
          span class: "text-warning ms-2" do
            Icon(icon: "exclamation-triangle-fill", label: translate("components.actor_card.non_manyfold_account"))
            t("components.actor_card.non_manyfold_account")
          end
        end
      end
      div class: "col col-auto" do
        open_button
      end
    end
  end
end
