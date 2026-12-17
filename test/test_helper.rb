# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"

require "fileutils"

# Start from an empty file. Transactional tests keep the suite itself clean, but
# anything that commits — script/dashboard_screenshot.rb, an interrupted run —
# leaves rows behind, and reloading the schema over them trips the occurrences
# foreign key.
FileUtils.rm_f(Dir[File.expand_path("dummy/db/test.sqlite3*", __dir__)])

require_relative "dummy/config/environment"
require "rails/test_help"

# Load the solid_errors tables from the gem's own installation template rather
# than a copy, so a schema change upstream shows up here instead of drifting.
schema = Pathname.new(Gem.loaded_specs.fetch("solid_errors").gem_dir)
  .join("lib/generators/solid_errors/install/templates/db/errors_schema.rb")

ActiveRecord::Schema.verbose = false
load schema

module SolidErrorsFrontendTestHelpers
  # Rails' own capture_error_reports only exists from 8.1, and the gem supports
  # 8.0 — so collect them here rather than pinning the suite to the newer Rails.
  Collected = Struct.new(:error, :handled, :severity, :source, :context) do
    alias_method :handled?, :handled
  end

  class Collector
    attr_reader :reports

    def initialize = @reports = []

    def report(error, handled:, severity:, source: nil, context: {})
      @reports << Collected.new(error, handled, severity, source, context)
    end
  end

  def collect_error_reports
    collector = Collector.new
    Rails.error.subscribe(collector)
    yield
    collector.reports
  ensure
    Rails.error.unsubscribe(collector)
  end

  # The URL Propshaft serves a file at right now, digest included.
  def asset_url(logical_path)
    "http://www.example.com#{Rails.application.assets.resolver.resolve(logical_path)}"
  end

  def with_config(**overrides)
    originals = overrides.keys.to_h { |key| [ key, SolidErrors::Frontend.public_send(key) ] }
    overrides.each { |key, value| SolidErrors::Frontend.public_send(:"#{key}=", value) }
    yield
  ensure
    originals.each { |key, value| SolidErrors::Frontend.public_send(:"#{key}=", value) }
  end
end

class ActiveSupport::TestCase
  include SolidErrorsFrontendTestHelpers

  setup do
    SolidErrors::Frontend.reset_error_classes!
    # The per-IP rate limit counts in Rails.cache, which outlives a single test.
    Rails.cache.clear
  end
end

# The pure-Ruby classes are exercised without Rails' test case machinery; they
# only need the helpers above.
class Minitest::Test
  include SolidErrorsFrontendTestHelpers
end
