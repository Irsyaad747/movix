class AddIndexToBookingCode < ActiveRecord::Migration[8.1]
  def change
    add_index :bookings,
              :booking_code,
              unique: true
  end
end
