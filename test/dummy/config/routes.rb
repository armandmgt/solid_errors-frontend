# frozen_string_literal: true

Rails.application.routes.draw do
  mount SolidErrors::Frontend::Engine, at: "/frontend_errors"

  # The dashboard itself, so the pairing can be exercised end to end by hand —
  # see script/dashboard_screenshot.rb.
  mount SolidErrors::Engine, at: "/solid_errors"

  get "/page" => "pages#show"
  get "/private_page" => "pages#private_page"
end
