class Components::SkipLink < Components::InputRow
  def initialize(target:, text:)
    @target = target
    @text = text
  end

  def view_template
    div class: "container-fluid skip-link text-bg-success p-2" do
      a(href: "##{@target}", class: "text-reset", tabindex: 0) { @text }
    end
  end
end
