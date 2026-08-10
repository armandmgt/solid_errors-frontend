# frozen_string_literal: true

module SolidErrors::Frontend
  class Engine < ::Rails::Engine
    isolate_namespace SolidErrors::Frontend

    # Serve app/assets/javascripts/solid_errors_frontend.js through the host's
    # asset pipeline. Propshaft and Sprockets both serve it; only Propshaft can
    # resolve the served URL back to a source file (see SourceMapper).
    initializer "solid_errors_frontend.assets" do |app|
      app.config.assets.paths << root.join("app/assets/javascripts") if app.config.respond_to?(:assets)
    end

    # Importmap::Engine's own "importmap" initializer draws every path in
    # config.importmap.paths, so ours has to be appended before it runs.
    initializer "solid_errors_frontend.importmap", before: "importmap" do |app|
      next unless app.config.respond_to?(:importmap)

      app.config.importmap.paths << root.join("config/importmap.rb")
      app.config.importmap.cache_sweepers << root.join("app/assets/javascripts")
    end

    # isolate_namespace keeps engine helpers out of the host's views, but
    # frontend_errors_tag has to be callable from the host layout.
    initializer "solid_errors_frontend.helpers" do
      ActiveSupport.on_load(:action_view) do
        include SolidErrors::Frontend::TagsHelper
      end
    end
  end
end
