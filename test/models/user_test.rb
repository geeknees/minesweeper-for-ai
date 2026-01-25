# ABOUTME: Validates basic user fields and slug behavior.
# ABOUTME: Ensures public URLs use the slug for identification.
require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "assigns slug and uses it for to_param" do
    user = User.create!(name: "Test User")

    assert user.slug.present?
    assert_equal user.slug, user.to_param
  end

  test "requires a name" do
    user = User.new

    assert_not user.valid?
    assert_includes user.errors[:name], "can't be blank"
  end
end
