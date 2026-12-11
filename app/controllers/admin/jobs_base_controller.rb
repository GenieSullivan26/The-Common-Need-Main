# frozen_string_literal: true

module Admin
  class JobsBaseController < ApplicationController
    before_action :authorize_jobs_admin!
    skip_after_action :verify_authorized

    private

    def authorize_jobs_admin!
      authorize :admin_jobs, :access?
    end
  end
end
