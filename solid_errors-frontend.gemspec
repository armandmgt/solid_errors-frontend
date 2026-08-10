# frozen_string_literal: true

require_relative "lib/solid_errors/frontend/version"

Gem::Specification.new do |spec|
  spec.name = "solid_errors-frontend"
  spec.version = SolidErrors::Frontend::VERSION
  spec.authors = [ "Armand Mégrot" ]
  spec.email = [ "armand.megrot@gmail.com" ]
  spec.license = "MIT"

  spec.summary = "Browser errors in your Solid Errors dashboard"
  spec.description = "Captures uncaught JavaScript exceptions, unhandled promise rejections, " \
                     "Stimulus controller errors and Turbo failures in the browser and reports " \
                     "them through ActiveSupport::ErrorReporter, so Solid Errors records them " \
                     "alongside server-side errors — with frames resolved back to your source " \
                     "files. A third-party companion gem, not affiliated with solid_errors."
  spec.homepage = "https://github.com/armandmgt/solid_errors-frontend"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*", "app/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE"]
  spec.require_paths = [ "lib" ]

  # rate_limit(name:) — used by the ingest controller to scope its per-IP limit —
  # only exists from Rails 8.0. On 7.2 the key is forwarded to before_action,
  # which raises; before 7.2 rate_limit doesn't exist at all.
  spec.add_dependency "railties", ">= 8.0"
  spec.add_dependency "actionpack", ">= 8.0"

  # solid_errors itself is deliberately absent: reports go through Rails.error, so
  # the gem works with no subscriber installed at all. It is a development
  # dependency (see Gemfile), because the pairing is what the tests assert.
end
