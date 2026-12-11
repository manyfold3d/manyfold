class UpdateMetadataFromLinkJob < ApplicationJob
  queue_as :low
  unique :until_executed

  def perform(link:, organize: false, apply_permissions_after_sync: nil)
    return unless (data = link.deserializer&.deserialize)
    linkable = link.linkable
    return unless UrlSafety.public?(link.url)
    # Preserve existing tags
    data[:tag_list]&.concat(linkable.tag_list)&.uniq
    # Update object
    linkable.update! data.except(:file_urls, :preview_filename, :models)
    # Import files for models
    if linkable.is_a? Model
      linkable.organize! if organize
      import_files(data, linkable)
    end
    # Import models for collections
    if linkable.is_a?(Collection) && data[:models]
      data[:models].each { CreateObjectFromUrlJob.perform_later(url: it, collection_id: linkable.id) }
    end
    # Apply default permissions
    if apply_permissions_after_sync
      linkable.update(permission_preset: apply_permissions_after_sync)
    end
    # If successful, set sync time
    link.update!(synced_at: Time.now.utc)
    Problem.create_or_clear(link, :http_error, false)
  rescue Faraday::Error => err
    Mosscap.logger.error err
    Problem.create_or_clear(link, :http_error, true, note: err.to_s)
  end

  def import_files(data, model)
    data.dig(:file_urls)&.each do
      url = it[:url].gsub(" ", "%20")
      file = model.create_or_update_file_from_url(url: url, filename: it[:filename])
      ExtractArchiveJob.perform_later(file.id, remove_when_complete: true) if file&.is_archive?
    rescue ActiveRecord::RecordInvalid
      Mosscap.logger.info("Couldn't add file #{it[:url]} to model #{model.to_param}")
    end
    # Select preview file
    model.update!(preview_file: model.model_files.find_by(filename: data[:preview_filename])) if data[:preview_filename].present?
  end
end
