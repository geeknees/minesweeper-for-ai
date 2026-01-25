# ABOUTME: Represents a public user identity that owns games.
# ABOUTME: Generates a random slug used in public URLs.
class User < ApplicationRecord
  has_one :user_token, dependent: :destroy
  has_many :games, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true

  before_validation :ensure_slug, on: :create

  def to_param
    slug
  end

  def self.generate_display_name
    adjectives = %w[brave bright clever cosmic gentle lucky rapid rogue silent vivid]
    animals = %w[badger cat crane dolphin fox hawk koi lynx otter raven]
    "#{adjectives.sample}-#{animals.sample}".tr(" ", "-")
  end

  private

  def ensure_slug
    return if slug.present?

    loop do
      candidate = SecureRandom.hex(12)
      next if self.class.exists?(slug: candidate)

      self.slug = candidate
      break
    end
  end
end
