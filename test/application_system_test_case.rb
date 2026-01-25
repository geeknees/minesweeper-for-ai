# ABOUTME: Configures headless browser usage for system tests.
# ABOUTME: Provides a shared base class for end-to-end coverage.
require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
