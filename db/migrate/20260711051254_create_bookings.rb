class CreateBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookings do |t|
      t.references :user, null: false, foreign_key: true
      t.references :showtime, null: false, foreign_key: true
      t.decimal :total_price
      t.string :status
      t.string :booking_code

      t.timestamps
    end
  end
end
