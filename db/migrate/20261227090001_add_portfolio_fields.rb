class AddPortfolioFields < ActiveRecord::Migration[8.1]
  def change
    # Movie metadata untuk tampilan kartu film
    add_column :movies, :poster_path, :string
    add_column :movies, :tagline, :string
    add_column :movies, :age_rating, :string, default: "13+"
    change_column_default :movies, :status, from: nil, to: "now_showing"

    # Lokasi bioskop per studio
    add_column :studios, :location, :string, default: "Setiabudi", null: false

    # Kolom pembayaran Midtrans
    add_column :payments, :order_id, :string
    add_column :payments, :snap_token, :string
    add_column :payments, :snap_redirect_url, :text
    add_index :payments, :order_id, unique: true

    # Integritas data inti
    add_index :seats, [ :showtime_id, :seat_number ], unique: true
    add_index :booking_seats, [ :booking_id, :seat_id ], unique: true
    add_index :bookings, :status
    add_index :showtimes, [ :show_date, :show_time ]
  end
end
