# frozen_string_literal: true

module SolidErrors::Frontend
  module TagsHelper
    # Configuration for the browser-side reporter, read by
    # solid_errors_frontend.js. A meta tag rather than an inline script so the
    # module stays a plain, cacheable asset and nothing has to be exempted from a
    # CSP.
    def frontend_errors_tag(**overrides)
      config = {
        endpoint: solid_errors_frontend.reports_path,
        maxReports: SolidErrors::Frontend.max_reports_per_page,
        maxMessageLength: SolidErrors::Frontend.max_message_length,
        maxFrames: SolidErrors::Frontend.max_frames
      }.merge(overrides)

      tag.meta(name: "solid-errors-frontend", content: config.to_json)
    end

    # Reports pages whose modules never ran, which the module reporter can't see.
    # Goes before javascript_importmap_tags: deferred scripts and modules run in
    # document order, and this one has to be listening first.
    def frontend_errors_boot_tag
      javascript_include_tag "solid_errors_frontend_boot", defer: true, nonce: true
    end
  end
end
