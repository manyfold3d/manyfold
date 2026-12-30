module FileHandlers
  # i18n-tasks-use t("file_handlers.environments.browser")
  # i18n-tasks-use t("file_handlers.environments.client")
  # i18n-tasks-use t("file_handlers.environments.preview_frame")
  # i18n-tasks-use t("file_handlers.environments.edit")
  # i18n-tasks-use t("file_handlers.environments.convert")
  # i18n-tasks-use t("file_handlers.environments.slice")
  # i18n-tasks-use t("file_handlers.environments.thumbnail")

  ALL_HANDLERS = []

  def self.handlers_for(environment:, mime_type:, output_type: nil)
    Mosscap.cache.fetch("FileHandlers_handlers_for_#{environment}_#{mime_type}_#{output_type}", expires_in: 1.hour) do
      Mosscap.logger.debug { "CACHE MISS for FileHandlers_handlers_for_#{environment}_#{mime_type}_#{output_type}" }
      ALL_HANDLERS # rubocop:disable Pundit/UsePolicyScope
        .select { it.const_get(:ENVIRONMENTS).include? environment }
        .select { it.can_load? mime_type }
        .select { output_type.nil? || it.can_save?(output_type) }
        .sort { |a, b| b&.priority <=> a&.priority }
    end
  end

  def self.environments
    ALL_HANDLERS.map { it.const_get(:ENVIRONMENTS) }.flatten.uniq
  end
end
