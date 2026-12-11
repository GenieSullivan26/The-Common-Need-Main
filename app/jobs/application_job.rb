# frozen_string_literal: true

class ApplicationJob < ActiveJob::Base
  retry_on ActiveRecord::Deadlocked, wait: 5.seconds, attempts: 3 if defined?(ActiveRecord::Deadlocked)
  discard_on ActiveJob::DeserializationError if defined?(ActiveJob::DeserializationError)
end
