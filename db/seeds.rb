# Seed data demo Movix.
# Aman dijalankan berulang: semua data aplikasi dihapus lalu dibuat ulang.
#
# Akun demo:
#   Admin    : admin@movix.test / password123   (bisa dioverride lewat ADMIN_EMAIL & ADMIN_PASSWORD)
#   Customer : demo@movix.test  / password123

require "time"

SEED_PASSWORD = ENV.fetch("ADMIN_PASSWORD", "password123")

puts "Membersihkan data lama..."
[ Payment, BookingSeat, Booking, Seat, Showtime, Studio, Movie, User ].each(&:delete_all)

ActiveRecord::Base.transaction do
  admin = User.create!(
    name: "Admin Movix",
    email: ENV.fetch("ADMIN_EMAIL", "admin@movix.test"),
    password: SEED_PASSWORD,
    password_confirmation: SEED_PASSWORD,
    role: :admin
  )

  customer = User.create!(
    name: "Demo Customer",
    email: "demo@movix.test",
    password: "password123",
    password_confirmation: "password123",
    role: :customer
  )

  movies_data = [
    {
      title: "Niskala: Cahaya di Ujung Dunia",
      genre: "Fiksi ilmiah",
      duration: 134,
      imdb_rating: 8.7,
      age_rating: "13+",
      tagline: "Cahaya di ujung dunia.",
      description: "Saat langit kehilangan cahaya, satu perjalanan kecil mengubah segalanya. " \
                   "Niskala mengajak penonton menelusuri harapan yang tersisa di ujung dunia.",
      poster_path: "posters/film-feature.webp",
      status: "now_showing"
    },
    {
      title: "Senja di Bioskop Tua",
      genre: "Drama",
      duration: 112,
      imdb_rating: 8.8,
      age_rating: "13+",
      tagline: "Kenangan yang belum selesai.",
      description: "Satu malam, satu bioskop tua, dan kenangan yang belum selesai. " \
                   "Sebuah cerita tentang perpisahan, ingatan, dan layar yang tak pernah benar-benar gelap.",
      poster_path: "posters/poster-senja.webp",
      status: "now_showing"
    },
    {
      title: "Komet Terakhir",
      genre: "Petualangan",
      duration: 118,
      imdb_rating: 9.1,
      age_rating: "13+",
      tagline: "Mengejar cahaya di langit.",
      description: "Perjalanan mengejar cahaya di langit membawa mereka lebih dekat pada arti pulang. " \
                   "Petualangan hangat tentang keberanian dan rasa ingin tahu.",
      poster_path: "posters/poster-komet.webp",
      status: "now_showing"
    },
    {
      title: "Rumah untuk Pulang",
      genre: "Keluarga",
      duration: 105,
      imdb_rating: 8.9,
      age_rating: "Semua umur",
      tagline: "Selalu ada ruang untuk cerita baru.",
      description: "Meja makan yang ramai selalu punya ruang untuk cerita baru. " \
                   "Kisah keluarga yang hangat tentang tempat paling nyaman untuk kembali.",
      poster_path: "posters/poster-rumah.webp",
      status: "now_showing"
    }
  ]

  movies = movies_data.map { |attrs| Movie.create!(attrs) }

  studios_data = [
    { name: "Studio 1", location: "Setiabudi", capacity: 80, price: 50_000, times: [ "13:10", "16:25", "19:40" ] },
    { name: "Studio 2", location: "Kemang", capacity: 80, price: 45_000, times: [ "12:40", "15:20", "18:10" ] },
    { name: "Studio 3", location: "Blok M", capacity: 80, price: 40_000, times: [ "11:50", "14:30", "17:15" ] }
  ]

  studios = studios_data.map do |data|
    Studio.create!(name: data[:name], location: data[:location], capacity: data[:capacity])
  end

  seat_rows = ("A".."H").to_a
  seat_columns = (1..10).to_a
  now = Time.current

  demo_showtime = nil

  movies.each do |movie|
    studios_data.each_with_index do |studio_data, studio_index|
      studio = studios[studio_index]

      (0..5).each do |day_offset|
        date = Date.current + day_offset

        studio_data[:times].each do |time_text|
          showtime = Showtime.create!(
            movie: movie,
            studio: studio,
            show_date: date,
            show_time: Time.zone.parse("2000-01-01 #{time_text}"),
            price: studio_data[:price]
          )

          seat_records = seat_rows.flat_map do |row|
            seat_columns.map do |column|
              {
                showtime_id: showtime.id,
                seat_number: "#{row}#{column}",
                booked: false,
                created_at: now,
                updated_at: now
              }
            end
          end
          Seat.insert_all(seat_records)

          if movie == movies.first && studio_data[:location] == "Setiabudi" && date == Date.current && time_text == "19:40"
            demo_showtime = showtime
          end
        end
      end
    end
  end

  # Contoh tiket lunas untuk akun demo (agar halaman riwayat & tiket langsung terlihat).
  if demo_showtime
    demo_seats = demo_showtime.seats.where(seat_number: [ "A4", "A5" ]).order(:seat_number).to_a
    booking = customer.bookings.create!(
      showtime: demo_showtime,
      booking_code: "MVX-DEMO01",
      total_price: demo_showtime.price * demo_seats.size,
      status: "paid"
    )
    demo_seats.each do |seat|
      booking.booking_seats.create!(seat: seat)
      seat.update!(booked: true)
    end
    Payment.create!(
      booking: booking,
      order_id: booking.booking_code,
      transaction_id: "demo-transaction-0001",
      amount: booking.total_price,
      payment_method: "qris",
      status: "paid",
      paid_at: now
    )
  end

  puts "Seed selesai:"
  puts "  Admin    : #{admin.email} / #{SEED_PASSWORD}"
  puts "  Customer : #{customer.email} / password123"
  puts "  Film     : #{Movie.count}, Studio: #{Studio.count}, Jadwal: #{Showtime.count}, Kursi: #{Seat.count}"
end
