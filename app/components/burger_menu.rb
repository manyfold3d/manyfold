# frozen_string_literal: true

class Components::BurgerMenu < Components::Base
  def initialize(small: false, direction: :down, id: SecureRandom.uuid, data: {}, label: nil, show_text: false)
    @label = label
    @small = small
    @id = id
    @data = data
    @direction = direction
    @show_text = show_text
  end

  def view_template
    classes = %w[btn btn-secondary]
    classes << "btn-sm" if @small
    div id: @id, data: @data, class: ("dropup" if @direction == :up) do
      button id: @id + "-button",
        data: {
          bs_toggle: "dropdown"
        },
        aria: {
          expanded: false,
          haspopup: "menu",
          controls: "#{@id}-menu"
        },
        class: classes.join(" "),
        tabindex: 0 do
        Icon icon: "list", role: "presentation"
        whitespace if @show_text
        span(class: @show_text ? nil : "visually-hidden") { @label || t("general.menu") }
      end
      ul class: "dropdown-menu dropdown-menu-end",
        id: "#{@id}-menu",
        role: "menu",
        aria: {labelledby: @id + "-button"} do
        yield
      end
    end
  end
end
