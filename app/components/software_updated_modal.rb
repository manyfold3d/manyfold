class Components::SoftwareUpdatedModal < Components::Base
  def render?
    current_user&.is_administrator? &&
      SiteSettings.show_release_notes &&
      SemanticRange.gt?(
        SemanticRange.clean(Rails.application.config.app_version) || "0.0.0",
        SiteSettings.release_notes_seen
      )
  end

  def view_template
    Modal(
      id: "software-updated",
      title: t("components.software_updated_modal.title", version: Rails.application.config.app_version),
      variant: :info,
      data: {
        controller: "software-updated-modal",
        software_updated_modal_version_value: Rails.application.config.app_version,
        software_updated_modal_save_path_value: settings_url
      }
    ) do
      div class: "row" do
        div class: "col" do
          Card(title: t("application.footer.sponsor")) do
            t("components.software_updated_modal.donate_html", url: "https://opencollective.com/manyfold/contribute")
          end
        end
        if SiteSettings.anonymous_usage_id.blank?
          div class: "col" do
            Card(title: t("settings.reporting.heading")) do
              t("components.software_updated_modal.usage_html", url: reporting_settings_url)
            end
          end
        end
      end
      ReleaseNotes(limit: 10)
    end
  end
end
