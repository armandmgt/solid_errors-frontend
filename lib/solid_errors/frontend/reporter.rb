# frozen_string_literal: true

module SolidErrors::Frontend
  # Hands a browser error to Rails' error reporter.
  #
  # SolidErrors::Subscriber is a plain ErrorSubscriber, so this is the way in:
  # going to SolidErrors::Error directly would bypass its sanitizer, fingerprint
  # dedup and occurrence creation. It also means solid_errors need not be loaded
  # at all — in an environment with no subscriber the report simply goes nowhere,
  # which is why the gem works in development and test.
  class Reporter
    def initialize(report, context: {}, source_mapper: SourceMapper.new)
      @report = report
      @context = context
      @source_mapper = source_mapper
    end

    def call
      error = build_error
      log(error) if SolidErrors::Frontend.log_reports?

      Rails.error.report(
        error,
        handled: @report.handled?,
        severity: @report.severity,
        source: @report.source,
        context: context
      )
    end

    private
      def build_error
        lines = backtrace
        error = @report.error_class.new((place(lines) if @report.private?) || @report.message)
        error.set_backtrace(lines)
        error
      end

      # Stands in for the message of a private report, so different bugs are still
      # told apart: "app/javascript/controllers/map_controller.js:17".
      def place(lines)
        root = "#{Rails.root}/"
        lines.find { |line| line.start_with?(root) }&.delete_prefix(root)&.sub(/:in `.*/, "")
      end

      def backtrace
        BacktraceFormatter.new(@source_mapper).call(@report.frames)
      end

      # Server-derived context is merged last, so it always wins: whatever a host
      # adds to `allowed_context_keys`, a client must never be able to overwrite
      # the identity we resolved for it.
      def context
        top_frame = @report.frames.first
        @report.context
          .merge(@context)
          .merge(column: top_frame&.column)
          .compact
      end

      def log(error)
        Rails.logger.warn do
          "[solid_errors_frontend] #{error.class.name}: #{error.message} " \
            "(#{@report.source}) #{error.backtrace&.first}"
        end
      end
  end
end
