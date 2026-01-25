# ABOUTME: Verifies the token issuance flow from the spectator UI.
# ABOUTME: Ensures basic bot checks allow human-like submissions.
require "application_system_test_case"

class UserCreatesTokenTest < ApplicationSystemTestCase
  include ActiveSupport::Testing::TimeHelpers

  test "user can create a token" do
    visit root_path

    assert_selector "form"
    travel 4.seconds do
      click_button "Create token"

      assert_text "Bearer token"
      assert_text "MINESWEEPER_BASE_URL"
    end
  end
end
