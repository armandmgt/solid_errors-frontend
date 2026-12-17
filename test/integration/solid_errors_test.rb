# frozen_string_literal: true

require "test_helper"

# What the gem exists for: a browser error arriving in the Solid Errors dashboard
# looking like any other error, with frames pointing at real source files.
class SolidErrorsTest < ActionDispatch::IntegrationTest
  test "records the browser error as a solid_errors row" do
    post_reports [ {
      name: "TypeError",
      message: "Cannot read properties of null (reading 'setCenter')",
      stack: stack,
      source: "window"
    } ]

    error = SolidErrors::Error.sole

    assert_equal "JS::TypeError", error.exception_class
    assert_equal "Cannot read properties of null (reading 'setCenter')", error.message
    assert_equal "javascript.window", error.source
    assert_equal "error", error.severity
    refute_predicate error, :resolved?
  end

  # The reason the formatter emits Ruby-shaped lines at all: Solid Errors parses
  # them, marks frames under Rails.root as application code, and renders the
  # surrounding source. Anything else degrades to unparsed text in the dashboard.
  test "the occurrence backtrace resolves to application source" do
    post_reports [ { name: "TypeError", message: "boom", stack: stack, source: "window" } ]

    lines = SolidErrors::Error.sole.occurrences.sole.backtrace
      .split("\n").map { |line| SolidErrors::BacktraceLine.parse(line) }

    assert_equal Rails.root.join("app/javascript/controllers/map_controller.js").to_s, lines.first.file
    assert_equal "17", lines.first.number
    assert_equal "Object.render", lines.first.method
    assert_predicate lines.first, :application?
    assert_equal "    this.map.setCenter(this.center)\n", lines.first.source[17]

    # The CDN frame isn't ours to resolve, so it stays unparsed rather than
    # pointing somewhere wrong.
    assert_nil lines.second.file
    refute_predicate lines.second, :application?
  end

  test "carries context onto the occurrence" do
    post_reports [ {
      name: "TypeError",
      message: "boom",
      stack: stack,
      source: "window",
      context: { url: "http://www.example.com/page", viewport: "1280x800" }
    } ]

    context = SolidErrors::Error.sole.occurrences.sole.context

    assert_equal "http://www.example.com/page", context["url"]
    assert_equal "1280x800", context["viewport"]
    assert_equal 15, context["column"]
  end

  # Solid Errors fingerprints on exception class + message + severity + source, so
  # without MessageNormalizer one recurring bug would open a new row per
  # occurrence — which is the whole reason the filters exist.
  test "one bug groups into one row however its message varies" do
    post_reports [ { name: "TypeError", message: "Failed to load http://www.example.com/activities/12", source: "window" } ]
    post_reports [ { name: "TypeError", message: "Failed to load http://www.example.com/activities/98", source: "window" } ]

    error = SolidErrors::Error.sole

    assert_equal "Failed to load <url>", error.message
    assert_equal 2, error.occurrences.count
  end

  # Severity and source are part of that fingerprint, so distinct capture sites
  # stay distinct rows even when the wording matches exactly.
  test "different capture sites stay separate rows" do
    post_reports [
      { name: "TypeError", message: "boom", source: "window" },
      { name: "TypeError", message: "boom", source: "turbo" }
    ]

    assert_equal [ "javascript.turbo", "javascript.window" ], SolidErrors::Error.pluck(:source).sort
    assert_equal [ "error", "warning" ], SolidErrors::Error.pluck(:severity).sort
  end

  private
    def stack
      <<~STACK
        TypeError: Cannot read properties of null (reading 'setCenter')
            at Object.render (#{asset_url("controllers/map_controller.js")}:17:15)
            at https://cdn.example.com/widget.js:9:1
      STACK
    end

    def post_reports(reports)
      post solid_errors_frontend.reports_path,
           params: { reports: reports }.to_json,
           headers: { "CONTENT_TYPE" => "application/json" }

      assert_response :no_content
    end
end
