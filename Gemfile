# frozen_string_literal: true

source "https://rubygems.org"

ruby ">= 3.2.0"

# Standalone Rails 8.0 Monolith
gem "rails", "~> 8.0.0"
gem "json", "~> 2.9"
gem "propshaft"
gem "puma", ">= 6.4"
gem "thruster", require: false

# PostgreSQL + PostGIS (Sole Data Store — Zero Redis)
gem "pg", "~> 1.5"
gem "activerecord-postgis-adapter", "~> 11.0.0"
gem "rgeo", "~> 3.0"
gem "rgeo-geojson", "~> 2.2"
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Authentication, Authorization, State Machines & Ops
gem "bcrypt", "~> 3.1.7"
gem "pundit", "~> 2.4"
gem "aasm", "~> 5.5"
gem "mission_control-jobs"

# Hotwire, Importmaps & DartSass (Zero Webpacker/Shakapacker, Zero Tailwind/Bootstrap)
gem "turbo-rails", "~> 2.0"
gem "stimulus-rails", "~> 1.3"
gem "importmap-rails", "~> 2.0"
gem "dartsass-rails"
gem "jbuilder"

group :development, :test do
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "rspec-rails", ">= 7.1"
  gem "capybara", "~> 3.40"
  gem "factory_bot_rails", "~> 6.4"
  gem "selenium-webdriver"
  gem "rubocop-rails-omakase", require: false
end

group :development do
  gem "web-console"
end
