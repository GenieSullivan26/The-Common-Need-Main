# frozen_string_literal: true

class PwaController < ApplicationController
  allow_unauthenticated_access
  skip_forgery_protection only: :service_worker
  layout false

  def manifest
    response.headers["Content-Type"] = "application/manifest+json; charset=utf-8"
    render template: "pwa/manifest", formats: [:json]
  end

  def service_worker
    response.headers["Content-Type"] = "application/javascript; charset=utf-8"
    response.headers["Service-Worker-Allowed"] = "/"
    render template: "pwa/service-worker", formats: [:js]
  end
end
