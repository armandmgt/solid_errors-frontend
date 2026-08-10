# frozen_string_literal: true

source "https://rubygems.org"

gemspec

gem "minitest", "~> 5.0"
gem "rake", "~> 13.0"
gem "rubocop-rails-omakase", require: false

# The dummy app under test/dummy. solid_errors is a development dependency only —
# the gem reports through Rails.error and needs no subscriber to work — but the
# pairing it exists for is exactly what the integration tests assert.
gem "importmap-rails"
gem "propshaft"
gem "solid_errors", ">= 0.7"
gem "sqlite3"
