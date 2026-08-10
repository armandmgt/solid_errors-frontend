# frozen_string_literal: true

SolidErrors::Frontend::Engine.routes.draw do
  post "/" => "reports#create", as: :reports
end
