# frozen_string_literal: true

require_relative "boot"

require "rails/all"

Bundler.require(*Rails.groups)

module TheCommonNeed
  class Application < Rails::Application
    config.load_defaults 8.0

    # Autoload domain layers cleanly
    config.autoload_lib(ignore: %w[assets tasks generators])
    config.autoload_paths += %W[
      #{root}/app/presenters
      #{root}/app/queries
      #{root}/app/services
      #{root}/app/policies
    ]

    # Locale & Time Zone
    config.time_zone = "Pacific Time (US & Canada)"
    config.i18n.default_locale = :en
    config.i18n.available_locales = %i[en es]

    # Zero-Redis Solid Stack (PostgreSQL-backed Queue, Cache & Cable)
    config.active_job.queue_adapter = :solid_queue
    config.solid_queue.connects_to = { database: { writing: :queue } }
    config.cache_store = :solid_cache_store

    # Mission Control Jobs restricted to local_node_admin / federation_admin
    config.mission_control.jobs.base_controller_class = "Admin::JobsBaseController"
    config.mission_control.jobs.http_basic_auth_enabled = false

    # ActiveRecord PostGIS schema dumping
    config.active_record.schema_format = :ruby

    # Generators default to RSpec
    config.generators do |g|
      g.test_framework :rspec
      g.stylesheets false
      g.helper false
    end
  end
end
