class Components::Modal < Components::Base
  def initialize(id:, title:, variant: :body, data: {})
    @id = id
    @title = title
    @data = data
    @variant = variant
  end

  def view_template
    div class: "modal fade modal-lg", id: @id, tabindex: "-1", aria: {labelledby: "#{@id}-label", hidden: "true"}, data: @data do
      div class: "modal-dialog" do
        div class: "modal-content border-#{@variant}" do
          div class: "modal-header bg-#{@variant}-subtle text-#{@variant}-emphasis" do
            h1(class: "modal-title fs-5", id: "#{@id}-label") { @title }
            button type: "button", class: "btn-close", "data-bs-dismiss": "modal", "aria-label": t("components.modal.close")
          end
          div class: "modal-body" do
            yield
          end
        end
      end
    end
  end
end
