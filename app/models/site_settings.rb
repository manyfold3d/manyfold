# RailsSettings Model
class SiteSettings < RailsSettings::Base
  cache_prefix { "v1" }

  field :model_tags_filter_stop_words, type: :boolean, default: true
  field :model_tags_tag_model_directory_name, type: :boolean, default: false
  field :model_tags_stop_words_locale, type: :string, default: "en"
  field :model_tags_custom_stop_words, type: :array, default: MediaType.indexable_extensions
  field :model_tags_auto_tag_new, type: :string, default: "!new"
  field :model_ignored_files, type: :array, default: [
    /^\.[^.]+/, # Hidden files starting with .
    /.*\/@eaDir\/.*/, # Synology temp files
    /__MACOSX/ # MACOS resource forks
  ], validates: {regex_array: {strict: true}}
  field :analyse_manifold, type: :boolean, default: false
  field :anonymous_usage_id, type: :string, default: nil
  field :default_viewer_role, type: :string, default: "member"
  field :default_signup_role, type: :string, default: "member"
  field :autocreate_creator_for_new_users, type: :boolean, default: false
  field :approve_signups, type: :boolean, default: true
  field :theme, type: :string, default: "default"
  field :default_library, type: :integer, default: nil
  field :show_libraries, type: :boolean, default: false
  field :registration_enabled, type: :boolean, default: (ENV.fetch("REGISTRATION", nil) == "enabled")

  field :site_name, type: :string, default: ENV.fetch("SITE_NAME", nil)
  field :site_tagline, type: :string, default: ENV.fetch("SITE_TAGLINE", nil)
  field :site_icon, type: :string, default: ENV.fetch("SITE_ICON", nil)
  field :about, type: :string, default: nil
  field :rules, type: :string, default: nil
  field :support_link, type: :string, default: nil

  LANDING_PAGES = [
    "dashboard", # i18n-tasks-use t('settings.landing_pages.dashboard')
    "my_models", # i18n-tasks-use t('settings.landing_pages.my_models')
    "all_models", # i18n-tasks-use t('settings.landing_pages.all_models')
    "all_creators", # i18n-tasks-use t('settings.landing_pages.all_creators')
    "all_collections" # i18n-tasks-use t('settings.landing_pages.all_collections')
  ]
  field :default_landing_page, type: :string, default: "dashboard", validates: {inclusion: {in: LANDING_PAGES}}

  field :enable_user_quota, type: :boolean, default: false
  field :default_user_quota, type: :integer, default: 0

  PREVIEW_RESOLUTIONS = [
    "128,128",
    "256,256",
    "512,512",
    "1024,1024",
    "2048,2048"
  ]

  field :pregenerate_downloads, type: :boolean, default: false
  field :download_expiry_time_in_hours, type: :integer, default: 24
  field :generate_image_derivatives, type: :boolean, default: false
  field :generate_model_renders, type: :boolean, default: false
  field :model_renders_size, type: :string, default: "512,512", validates: {inclusion: {in: PREVIEW_RESOLUTIONS}}

  field :allow_robots, type: :boolean, default: false
  field :allow_ai_bots, type: :boolean, default: false
  field :default_indexable, type: :boolean, default: false
  field :default_ai_indexable, type: :boolean, default: false

  field :myminifactory_api_key, type: :string
  field :thingiverse_api_key, type: :string
  field :cults3d_api_key, type: :string
  field :cults3d_api_username, type: :string

  field :show_release_notes, type: :boolean, default: true
  field :release_notes_seen, type: :string, default: "0.0.1"

  def self.email_configured?
    !Rails.env.production? || ENV.fetch("SMTP_SERVER", false)
  end

  def self.max_file_upload_size
    ENV.fetch("MAX_FILE_UPLOAD_SIZE", 1_073_741_824).to_i
  end

  def self.max_file_extract_size
    ENV.fetch("MAX_FILE_EXTRACT_SIZE", 1_073_741_824).to_i
  end

  def self.demo_mode_enabled?
    Rails.application.config.manyfold_features[:demo_mode]
  end

  def self.multiuser_enabled?
    Rails.application.config.manyfold_features[:multiuser]
  end

  def self.federation_enabled?
    Rails.application.config.manyfold_features[:federation]
  end

  def self.oidc_enabled?
    Rails.application.config.manyfold_features[:oidc]
  end

  def self.social_enabled?
    multiuser_enabled? || federation_enabled?
  end

  def self.ignored_file?(pathname)
    patterns ||= model_ignored_files
    safe_pathname = pathname.valid_encoding? ? pathname : pathname.scrub
    ((safe_pathname.split(File::SEPARATOR) + File.split(safe_pathname)) - ["."]).any? do |path_component|
      patterns.any? { |pattern| path_component =~ pattern.to_regexp }
    end
  end

  def self.fasp_data_sharing_enabled?
    federation_enabled? && FaspClient::Provider.any? { it.has_capability? :account_search }
  end

  AVAILABLE_THEMES = [
    "brite",
    "cerulean",
    "cosmo",
    "cyborg",
    "darkly",
    "default",
    "flatly",
    "journal",
    "litera",
    "lumen",
    "materia",
    "minty",
    "pulse",
    "quartz",
    "sandstone",
    "simplex",
    "sketchy",
    "slate",
    "solar",
    "spacelab",
    "superhero",
    "united",
    "vapor",
    "yeti",
    "zephyr"
  ]

  def self.validated_theme
    AVAILABLE_THEMES.include?(theme) ? theme : "default"
  end

  def self.remove_field(field)
    setting = SiteSettings.find_by(var: field)
    if setting
      previous_value = setting.value
      setting.destroy!
      previous_value
    end
  end

  module UserDefaults
    RENDERER = ActiveSupport::HashWithIndifferentAccess.new(
      auto_load_max_size: 0,
      grid_width: 200,
      grid_depth: 200,
      show_grid: true,
      enable_pan_zoom: false,
      background_colour: "#000000",
      object_colour: "#ffffff",
      render_style: "original"
    )

    PAGINATION = ActiveSupport::HashWithIndifferentAccess.new(
      per_page: 12
    )

    TAG_CLOUD = ActiveSupport::HashWithIndifferentAccess.new(
      threshold: 2,
      heatmap: true,
      keypair: true,
      sorting: "frequency"
    )

    FILE_LIST = ActiveSupport::HashWithIndifferentAccess.new(
      hide_presupported_versions: true
    )
  end
end
