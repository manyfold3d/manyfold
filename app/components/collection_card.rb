# frozen_string_literal: true

class Components::CollectionCard < Components::Base
  include Phlex::Rails::Helpers::ImageTag
  include Phlex::Rails::Helpers::Sanitize
  include Phlex::Rails::Helpers::LinkTo
  include Phlex::Rails::Helpers::TurboStreamFrom

  register_value_helper :policy
  register_value_helper :policy_scope

  def initialize(collection:)
    @collection = collection
    @actor = @collection.fedipub_actor
  end

  def view_template
    div class: "col mb-3" do
      turbo_stream_from @collection
      Card(
        variant: nil,
        class_name: "h-100",
        footer: -> { actions },
        header: -> { PreviewFrame(object: @collection) },
        title: -> { title }
      ) do
        info_row
      end
    end
  end

  private

  def title
    AccessIndicator(object: @collection)
    whitespace
    span { @collection.name }
  end

  def credits
    ul class: "list-unstyled mb-0" do
      if @actor && !@actor.local
        if (creator = @actor.extensions["attributedTo"])
          li { creator target: creator["url"], name: creator["name"] }
        end
        collections = Array.new(@actor.extensions["context"] || [])
        if collections.any?
          li { collection(target: collections.first["url"], name: collections.first["name"], count: collections.count) }
        end
      else
        li { creator target: @collection.creator, name: @collection.creator.name } if @collection.creator
        li { collection target: @collection.collection, name: @collection.collection.name } if @collection.collection
      end
    end
  end

  def creator(target:, name:)
    Icon icon: "person", label: Creator.model_name.human
    whitespace
    link_to name, target, "aria-label": [Creator.model_name.human, name].join(": ")
  end

  def collection(target:, name:)
    Icon icon: "collection", label: Collection.model_name.human
    whitespace
    link_to name, target, "aria-label": [Collection.model_name.human, name].join(": ")
  end

  def caption
    summary = @collection.try(:caption) || @actor.extensions&.dig("summary")
    if summary.present?
      p class: "text-muted" do
        sanitize summary.split("</p>", 2).first
      end
    end
  end

  def info_row
    small do
      caption
      credits
    end
  end

  def actions
    div class: "row" do
      div class: "col" do
        model_count = policy_scope(@collection.models).count
        collection_count = policy_scope(@collection.collections).count
        div class: "col" do
          if policy(@collection).show?
            GoButton(
              label: "#{model_count} #{Model.model_name.human count: model_count}",
              aria_label: @collection.remote? ?
                translate("components.collection_card.models_button.remote_label", name: @collection.name) :
                translate("components.collection_card.models_button.label", name: @collection.name),
              href: collection_path(@collection),
              variant: "primary",
              small: true
            )
          end
          whitespace
          if policy(@collection).show? && !@collection.collections.empty?
            GoButton(
              label: "#{collection_count} #{Collection.model_name.human count: collection_count}",
              aria_label: @collection.remote? ?
                translate("components.collection_card.collections_button.remote_label", name: @collection.name) :
                translate("components.collection_card.collections_button.label", name: @collection.name),
              href: collection_path(@collection),
              variant: "primary",
              small: true
            )
          end
        end
      end
      div class: "col col-auto" do
        BurgerMenu(small: true, label: translate("components.collection_card.action_menu.label")) do
          DropdownItem(icon: "pencil", label: translate("general.edit"), path: edit_collection_path(@collection), aria_label: translate("components.collection_card.edit_button.label", name: @collection.name)) if policy(@collection).edit?
          DropdownItem(icon: "trash", label: translate("general.delete"), path: collection_path(@collection), method: :delete, aria_label: translate("components.collection_card.delete_button.label", name: @collection.name), confirm: t("collections.destroy.confirm")) if policy(@collection).destroy?
          DropdownItem(icon: "flag", label: translate("general.report", type: ""), path: new_collection_report_path(@collection)) if SiteSettings.multiuser_enabled?
        end
      end
    end
  end
end
