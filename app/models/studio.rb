class Studio < ApplicationRecord
  has_many :showtimes, dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :location }
  validates :location, presence: true
  validates :capacity, presence: true, numericality: { only_integer: true, greater_than: 0 }
end
