# frozen_string_literal: true

# Renders the Solid Errors dashboard with browser errors in it, for the README
# screenshots. Everything here goes through the real ingest endpoint, so what the
# images show is what the gem actually produces.
#
#   bundle exec ruby script/dashboard_screenshot.rb
#
# Writes tmp/index.html and tmp/error.html. The dashboard layout inlines its own
# CSS, so those files render standalone in a browser.

ENV["RAILS_ENV"] = "test"

require "fileutils"

# Start from an empty database: reloading the schema over existing rows trips the
# occurrences foreign key, and the dashboard should show only what this run seeds.
FileUtils.rm_f(Dir[File.expand_path("../test/dummy/db/test.sqlite3*", __dir__)])

require_relative "../test/dummy/config/environment"
require "action_dispatch/testing/integration"

schema = Pathname.new(Gem.loaded_specs.fetch("solid_errors").gem_dir)
  .join("lib/generators/solid_errors/install/templates/db/errors_schema.rb")
ActiveRecord::Schema.verbose = false
load schema

session = ActionDispatch::Integration::Session.new(Rails.application)
session.host! "www.example.com"

def report(session, attributes)
  session.post "/frontend_errors/",
               params: { reports: [ attributes ] }.to_json,
               headers: { "CONTENT_TYPE" => "application/json" }
  raise "ingest failed: #{session.response.status}" unless session.response.status == 204
end

# A Stimulus controller blowing up on a null map — the canonical case, and the
# one whose frames resolve back to application source.
report session, {
  name: "TypeError",
  message: "Cannot read properties of null (reading 'setCenter')",
  source: "stimulus",
  stack: <<~STACK,
    TypeError: Cannot read properties of null (reading 'setCenter')
        at Object.render (http://www.example.com/assets/controllers/map_controller-4f2d81ba.js:17:15)
        at Object.connect (http://www.example.com/assets/controllers/map_controller-4f2d81ba.js:12:10)
        at http://www.example.com/assets/application-9c1e77de.js:3:1
        at https://cdn.example.com/analytics.js:2:41065
  STACK
  context: { url: "https://example.com/activities/1284", viewport: "1512x857", identifier: "map" }
}

# A Turbo failure, to show the severity and capture site varying.
report session, {
  name: "TurboFrameMissing",
  message: "Response missing turbo-frame #activity_stats",
  source: "turbo",
  context: { url: "https://example.com/activities/1284", frame_id: "activity_stats", status: 500 }
}

# And a server-side error, so the index shows browser errors sitting alongside
# them rather than in a list of their own.
begin
  nil.distance_in_meters
rescue => error
  Rails.error.report(error, handled: false, severity: :error, source: "application")
end

FileUtils.mkdir_p("tmp")

# The dashboard's last two metadata rows are the local project and gem roots —
# absolute paths off whichever machine rendered this. Nothing else is touched;
# this is the same omission a crop would make if they sat at the edge.
HIDE_LOCAL_PATHS = <<~HTML
  <style>dl.grid > div:nth-last-child(-n+2) { display: none }</style>
HTML

def save(session, path, file)
  session.get path
  raise "dashboard returned #{session.response.status} for #{path}" unless session.response.status == 200

  File.write(file, session.response.body.sub("</head>", "#{HIDE_LOCAL_PATHS}</head>"))
end

save session, "/solid_errors", "tmp/index.html"

# The engine draws its errors resource at path: "", so a single error lives at
# /solid_errors/:id rather than /solid_errors/errors/:id.
save session, "/solid_errors/#{SolidErrors::Error.find_by(exception_class: "JS::TypeError").id}", "tmp/error.html"

puts "wrote tmp/index.html and tmp/error.html"
