ENV["RAILS_ENV"] ||= "test"

if ENV["COVERAGE"] == "1"
  require "simplecov"
  SimpleCov.start "rails" do
    enable_coverage :branch
    group "Workers", "app/sidekiq"
  end
end

require_relative "../config/environment"
require "rails/test_help"

require 'webmock/minitest'
require 'mocha/minitest'

require 'sidekiq_unique_jobs/testing'
Sidekiq.testing!(:fake)

class ActiveSupport::TestCase
  Shoulda::Matchers.configure do |config|
    config.integrate do |with|
      with.test_framework :minitest
      with.library :rails
    end
  end
end
