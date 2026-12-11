# frozen_string_literal: true

# An image that is scaled to fit within its container, and
# fills any the uncovered background area with a zoomed blurred version
# of itself
class Components::ContainedImageWithBackdrop < Components::Base
  def initialize(src:, alt:)
    @src = src
    @alt = alt
  end

  def view_template
    div class: "contained-image-with-backdrop-component" do
      img class: "contained-image-with-backdrop-component-backdrop", src: @src, alt: @alt
      img class: "contained-image-with-backdrop-component-original", src: @src, alt: @alt
    end
  end
end
