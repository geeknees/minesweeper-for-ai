# ABOUTME: Stores hashed bearer tokens for API authentication.
# ABOUTME: Issues one-time tokens without persisting plaintext.
require "digest"
class UserToken < ApplicationRecord
  belongs_to :user

  validates :token_digest, presence: true, uniqueness: true
  validates :user_id, uniqueness: true

  def self.issue_for(user)
    token = SecureRandom.hex(32)
    digest = digest_token(token)
    create!(user: user, token_digest: digest)
    token
  end

  def self.digest_token(token)
    Digest::SHA256.hexdigest(token)
  end
end
