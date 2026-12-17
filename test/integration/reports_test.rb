# frozen_string_literal: true

require "test_helper"

class ReportsTest < ActionDispatch::IntegrationTest
  # A stack as Chrome actually emits it, pointing at the dummy app's assets so the
  # Propshaft digest reversal has something to resolve.
  STACK = <<~STACK
    TypeError: Cannot read properties of null (reading 'setCenter')
        at Object.render (http://www.example.com/assets/controllers/map_controller-abc12345.js:17:15)
        at http://www.example.com/assets/application-def67890.js:1:1
        at https://cdn.example.com/widget.js:9:1
  STACK

  test "reports a browser error through Rails.error" do
    report = assert_error_reported(SolidErrors::Frontend::BrowserError) do
      post_reports [ {
        name: "TypeError",
        message: "Cannot read properties of null (reading 'setCenter')",
        stack: STACK,
        source: "window"
      } ]
    end

    assert_response :no_content
    assert_equal "JS::TypeError", report.error.class.name
    assert_equal "Cannot read properties of null (reading 'setCenter')", report.error.message
    assert_equal "javascript.window", report.source
    assert_equal :error, report.severity
    refute_predicate report, :handled?
  end

  test "rewrites frames of our own assets into ruby backtrace lines" do
    report = assert_error_reported(SolidErrors::Frontend::BrowserError) do
      post_reports [ { name: "TypeError", message: "boom", stack: STACK, source: "window" } ]
    end

    backtrace = report.error.backtrace

    assert_equal "#{Rails.root.join("app/javascript/controllers/map_controller.js")}:17:in `Object.render'",
                 backtrace.first
    assert_equal "#{Rails.root.join("app/javascript/application.js")}:1:in `<anonymous>'", backtrace.second
    # Not one of ours, so there's nothing to resolve it to — kept verbatim.
    assert_equal "at https://cdn.example.com/widget.js:9:1", backtrace.third
  end

  test "attaches page context and the column of the top frame" do
    report = assert_error_reported(SolidErrors::Frontend::BrowserError) do
      post_reports [ {
        message: "boom",
        source: "stimulus",
        stack: "    at connect (http://www.example.com/assets/application-def67890.js:3:7)",
        context: { url: "http://www.example.com/page", identifier: "map" }
      } ]
    end

    assert_equal "map", report.context[:identifier]
    assert_equal "http://www.example.com/page", report.context[:url]
    assert_equal 7, report.context[:column]
  end

  # The place in the source takes over from the message, or every TypeError on
  # these pages would be one row.
  test "a private report is told apart by place instead of message" do
    application = Rails.application.assets.resolver.resolve("application.js")

    reports = collect_error_reports do
      post_reports [
        { name: "TypeError", private: true, stack: "    at https://cdn.example.com/widget.js:9:1\n    at http://www.example.com#{application}:1:1" },
        { name: "TypeError", private: true, stack: "    at http://www.example.com#{application}:3:7" },
        { name: "TypeError", private: true, message: "sent anyway" }
      ]
    end

    assert_equal [ "app/javascript/application.js:1", "app/javascript/application.js:3", "TypeError" ], reports.map { |report| report.error.message }
  end

  # The allowlist is configurable, so a host could add a key that collides with
  # something its own `context` lambda resolves. Server-derived context has to
  # win, or a client could attribute its errors to another user.
  test "client context cannot overwrite server-derived context" do
    report = with_config(
      context: -> { { user_id: 1 } },
      allowed_context_keys: SolidErrors::Frontend.allowed_context_keys + %w[user_id]
    ) do
      assert_error_reported(SolidErrors::Frontend::BrowserError) do
        post_reports [ { message: "boom", context: { user_id: 99 } } ]
      end
    end

    assert_equal 1, report.context[:user_id]
  end

  # Solid Errors fingerprints on source and severity as well as class and
  # message, so the capture site has to survive the round trip for a Turbo
  # failure not to group with an identically-worded uncaught exception.
  test "labels the capture site" do
    reports = collect_error_reports do
      post_reports [
        { name: "TypeError", message: "boom", source: "window" },
        { name: "TurboFrameMissing", message: "boom", source: "turbo" }
      ]
    end

    assert_equal [ "javascript.window", "javascript.turbo" ], reports.map(&:source)
    assert_equal [ :error, :warning ], reports.map(&:severity)
    assert_equal [ false, true ], reports.map(&:handled?)
  end

  test "does not require a session" do
    assert_error_reported(SolidErrors::Frontend::BrowserError) do
      post_reports [ { name: "Error", message: "boom on the sign-in page", source: "window" } ]
    end

    assert_response :no_content
  end

  test "refuses an oversized body" do
    assert_no_error_reported do
      post_reports [ { message: "x" * 100_000 } ]
    end

    assert_response :content_too_large
  end

  test "accepts garbage without reporting anything" do
    assert_no_error_reported do
      post solid_errors_frontend.reports_path, params: "not json",
           headers: { "CONTENT_TYPE" => "application/json" }
    end

    assert_response :no_content
  end

  test "drops reports with nothing to say" do
    assert_no_error_reported do
      post_reports [ { message: "   " }, {} ]
    end

    assert_response :no_content
  end

  # The endpoint is unauthenticated, so this is its main defence. It counts
  # through Rails.cache#increment — the dummy app uses a :memory_store, because
  # against a :null_store this test would pass without limiting anything.
  #
  # The limit is read when the controller class is defined, so this exercises the
  # shipped default rather than a value set here.
  test "rate limits by ip" do
    (SolidErrors::Frontend.rate_limit_to + 1).times do
      post_reports [ { name: "Error", message: "boom", source: "window" } ]
    end

    assert_response :too_many_requests
  end

  private
    def post_reports(reports)
      post solid_errors_frontend.reports_path,
           params: { reports: reports }.to_json,
           headers: { "CONTENT_TYPE" => "application/json" }
    end
end
