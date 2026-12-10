class Components::AccessIndicator < Components::Base
  # @param object[CaberSubject] The object to show the access details for; must include the CaberSubject concern
  # @param icon[boolean] Whether or not to show an indicator icon
  # @param text[boolean] Whether or not to show a indicator text
  def initialize(object:, icon: true, text: false)
    @object = object
    @icon = icon
    @text = text
  end

  def render?
    SiteSettings.multiuser_enabled? && (current_user&.is_moderator? || current_user&.owns?(@object) || @object.remote?)
  end

  def view_template
    span do
      if @object.remote?
        if @icon
          span(class: "text-success") do
            span(title: @object.fedipub_actor.at_address) { "⁂" }
          end
        end
        whitespace
        if @text
          a(href: @object.fedipub_actor.profile_url) { @object.fedipub_actor.at_address }
        end
      elsif @object.private?
        span(class: "text-danger") { Icon(icon: "lock-fill", label: t("general.private")) } if @icon
        if @text
          whitespace
          span { t("general.private") }
        end
      elsif @object.public?
        span(class: "text-success") { Icon(icon: "eye-fill", label: t("general.public")) } if @icon
        if @text
          whitespace
          span { t("general.public") }
        end
      else
        span(class: "text-info") { Icon(icon: "unlock", label: t("general.shared")) } if @icon
        if @text
          whitespace
          span { t("general.shared") }
        end
      end
    end
  end
end
