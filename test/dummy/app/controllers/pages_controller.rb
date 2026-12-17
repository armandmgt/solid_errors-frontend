# frozen_string_literal: true

# Stands in for a host application page, so the helper is exercised the way a
# real layout calls it — from outside the engine.
class PagesController < ActionController::Base
  def show
    render inline: "<head><%= frontend_errors_tag %><%= frontend_errors_boot_tag %></head>"
  end
end
