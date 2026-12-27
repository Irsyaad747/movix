class BookingSeat < ApplicationRecord
  belongs_to :booking
  belongs_to :seat

  validates :seat_id, uniqueness: { scope: :booking_id }
end
