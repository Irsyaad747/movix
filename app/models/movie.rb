class Movie < ApplicationRecord
  has_many :showtimes, dependent: :destroy

  validates :title, presence: true
  validates :genre, presence: true
  validates :duration, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :imdb_rating, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 10 }, allow_nil: true
  validates :status, inclusion: { in: %w[now_showing coming_soon] }
  validates :trailer_url, format: { with: %r{\Ahttps?://\S+\z}i, message: "harus diawali http:// atau https://" }, allow_blank: true

  enum :status, {
    now_showing: "now_showing",
    coming_soon: "coming_soon"
  }
end
