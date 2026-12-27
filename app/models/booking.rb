class Booking < ApplicationRecord
  belongs_to :user
  belongs_to :showtime

  has_many :booking_seats, dependent: :destroy
  has_many :seats, through: :booking_seats
  has_one :payment, dependent: :destroy

  validates :booking_code, presence: true, uniqueness: true
  validates :total_price, numericality: { greater_than: 0 }

  enum :status, {
    pending: "pending",
    paid: "paid",
    cancelled: "cancelled",
    expired: "expired"
  }

  scope :recent, -> { order(created_at: :desc) }

  # Melepas kursi milik booking ini agar bisa dipesan lagi.
  # Dipakai saat booking dibatalkan atau kedaluwarsa.
  def release_seats!
    booking_seats.includes(:seat).find_each do |booking_seat|
      booking_seat.seat.update!(booked: false)
    end
  end

  def active?
    pending?
  end
end
