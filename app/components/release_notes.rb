class Components::ReleaseNotes < Components::Base
  register_output_helper :markdownify

  def initialize(limit: 100)
    @limit = limit
  end

  def before_template
    @releases = JSON.load(Rails.root.join("releases.json")) # rubocop:disable Security/JSONLoad
  rescue Errno::ENOENT, Errno::EACCES
    @releases = []
  end

  def view_template
    h3 { t(".release_notes") }
    first = true

    div class: "accordion", id: "releasenotes" do
      @releases.first(@limit).each do |release|
        accordion_id = "release-#{release["id"]}"
        div class: "accordion-item" do
          h2 class: "accordion-header" do
            button class: "accordion-button #{"collapsed" unless first}", type: "button",
              data: {
                bs_toggle: "collapse",
                bs_target: "##{accordion_id}"
              },
              aria: {
                expanded: first,
                controls: accordion_id
              } do
              release["name"]
            end
          end
          div id: accordion_id, class: "accordion-collapse collapse #{"show" if first}", data_bs_parent: "#releasenotes" do
            div class: "accordion-body" do
              markdownify release["body"]
              p { small { em { "released #{release["published_at"].to_date}" } } }
            end
          end
          first = false
        end
      end
    end
  end
end
