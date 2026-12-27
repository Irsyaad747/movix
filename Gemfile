source "https://rubygems.org"

gem "rails", "~> 8.1.4"

# Asset pipeline and server
gem "propshaft"
gem "puma", ">= 5.0"
gem "thruster", require: false

# Databases: SQLite for local development/test, PostgreSQL (Supabase) for production
gem "pg", "~> 1.5"

# Frontend
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "tailwindcss-rails"

# Auth & utilities
gem "bcrypt", "~> 3.1.7"
gem "bootsnap", require: false
gem "tzinfo-data", platforms: %i[ windows jruby ]

group :development, :test do
  gem "sqlite3", ">= 2.9.6"
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
end

group :development do
  gem "web-console"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
end
