class Showtime < ApplicationRecord
  belongs_to :movie
  belongs_to :studio

  has_many :seats, dependent: :destroy
  has_many :bookings, dependent: :destroy

  validates :show_date, presence: true
  validates :show_time, presence: true
  validates :price, presence: true, numericality: { greater_than: 0 }

  scope :chronological, -> { order(:show_date, :show_time) }
  scope :from_today, -> { where(show_date: Date.current..) }
  scope :upcoming, -> { from_today.chronological }

  def seats_available
    seats.where(booked: false).count
  end
end
