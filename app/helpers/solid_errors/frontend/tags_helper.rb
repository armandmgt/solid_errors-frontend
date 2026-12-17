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
        maxFrames: SolidErrors::Frontend.max_frames,
        private: SolidErrors::Frontend.private_reports
      }.merge(overrides)

      tag.meta(name: "solid-errors-frontend", content: config.to_json)
    end
  end
end
