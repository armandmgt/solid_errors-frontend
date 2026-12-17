# frozen_string_literal: true

require "test_helper"

# isolate_namespace keeps engine helpers out of the host's views, so the engine
# installs this one explicitly. Rendering it from a host controller is what proves
# that wiring, and that the mounted path resolves from outside the engine.
class TagsHelperTest < ActionDispatch::IntegrationTest
  test "renders the browser configuration as a meta tag" do
    get "/page"

    config = JSON.parse(css_select("meta[name='solid-errors-frontend']").sole["content"])

    assert_equal "/frontend_errors/", config["endpoint"]
    assert_equal SolidErrors::Frontend.max_reports_per_page, config["maxReports"]
    assert_equal SolidErrors::Frontend.max_message_length, config["maxMessageLength"]
    assert_equal SolidErrors::Frontend.max_frames, config["maxFrames"]
  end

  # A module would stop together with the ones it has to report on.
  test "renders the boot script as a deferred classic script that is served" do
    get "/page"

    script = css_select("script[src*='solid_errors_frontend_boot']").sole

    assert script.key?("defer")
    assert_nil script["type"]

    get script["src"]

    assert_response :success
  end
end
