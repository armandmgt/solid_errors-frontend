# frozen_string_literal: true

require "rails"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"

require "propshaft"
require "importmap-rails"
require "solid_errors"
require "solid_errors/frontend"

module Dummy
  class Application < Rails::Application
    config.load_defaults 8.0

    config.root = File.expand_path("..", __dir__)
    config.eager_load = false
    config.secret_key_base = "dummy" * 10
    config.logger = ActiveSupport::Logger.new(File::NULL)

    # rate_limit counts through Rails.cache#increment; with the :null_store a test
    # asserting the limit would silently pass whatever the code did.
    config.cache_store = :memory_store

    config.active_record.maintain_test_schema = false

    # :rescuable, not :none — Rails 8.1 signals the rate limit by raising
    # ActionController::TooManyRequests, which has to be rendered as its 429
    # rather than escaping into the test.
    config.action_dispatch.show_exceptions = :rescuable
  end
end
