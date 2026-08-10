# frozen_string_literal: true

Rails.application.routes.draw do
  mount SolidErrors::Frontend::Engine, at: "/frontend_errors"

  get "/page" => "pages#show"
end
