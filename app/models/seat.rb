class Seat < ApplicationRecord
  belongs_to :showtime

  has_many :booking_seats, dependent: :destroy
  has_many :bookings, through: :booking_seats

  validates :seat_number, presence: true, uniqueness: { scope: :showtime_id }

  scope :available, -> { where(booked: false) }
end
