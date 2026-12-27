# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_27_090001) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "booking_seats", force: :cascade do |t|
    t.integer "booking_id", null: false
    t.datetime "created_at", null: false
    t.integer "seat_id", null: false
    t.datetime "updated_at", null: false
    t.index ["booking_id", "seat_id"], name: "index_booking_seats_on_booking_id_and_seat_id", unique: true
    t.index ["booking_id"], name: "index_booking_seats_on_booking_id"
    t.index ["seat_id"], name: "index_booking_seats_on_seat_id"
  end

  create_table "bookings", force: :cascade do |t|
    t.string "booking_code"
    t.datetime "created_at", null: false
    t.integer "showtime_id", null: false
    t.string "status"
    t.decimal "total_price"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["booking_code"], name: "index_bookings_on_booking_code", unique: true
    t.index ["showtime_id"], name: "index_bookings_on_showtime_id"
    t.index ["status"], name: "index_bookings_on_status"
    t.index ["user_id"], name: "index_bookings_on_user_id"
  end

  create_table "movies", force: :cascade do |t|
    t.string "age_rating", default: "13+"
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "duration"
    t.string "genre"
    t.decimal "imdb_rating"
    t.string "poster_path"
    t.date "release_date"
    t.string "status", default: "now_showing"
    t.string "tagline"
    t.string "title"
    t.string "trailer_url"
    t.datetime "updated_at", null: false
  end

  create_table "payments", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2
    t.integer "booking_id", null: false
    t.datetime "created_at", null: false
    t.string "order_id"
    t.datetime "paid_at"
    t.string "payment_method"
    t.text "snap_redirect_url"
    t.string "snap_token"
    t.string "status", default: "pending"
    t.string "transaction_id"
    t.datetime "updated_at", null: false
    t.index ["booking_id"], name: "index_payments_on_booking_id"
    t.index ["order_id"], name: "index_payments_on_order_id", unique: true
    t.index ["transaction_id"], name: "index_payments_on_transaction_id", unique: true
  end

  create_table "seats", force: :cascade do |t|
    t.boolean "booked", default: false
    t.datetime "created_at", null: false
    t.string "seat_number"
    t.integer "showtime_id", null: false
    t.datetime "updated_at", null: false
    t.index ["showtime_id", "seat_number"], name: "index_seats_on_showtime_id_and_seat_number", unique: true
    t.index ["showtime_id"], name: "index_seats_on_showtime_id"
  end

  create_table "showtimes", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "movie_id", null: false
    t.decimal "price"
    t.date "show_date"
    t.time "show_time"
    t.integer "studio_id", null: false
    t.datetime "updated_at", null: false
    t.index ["movie_id"], name: "index_showtimes_on_movie_id"
    t.index ["show_date", "show_time"], name: "index_showtimes_on_show_date_and_show_time"
    t.index ["studio_id"], name: "index_showtimes_on_studio_id"
  end

  create_table "studios", force: :cascade do |t|
    t.integer "capacity"
    t.datetime "created_at", null: false
    t.string "location", default: "Setiabudi", null: false
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email"
    t.string "name"
    t.string "password_digest"
    t.integer "role", default: 0
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "booking_seats", "bookings"
  add_foreign_key "booking_seats", "seats"
  add_foreign_key "bookings", "showtimes"
  add_foreign_key "bookings", "users"
  add_foreign_key "payments", "bookings"
  add_foreign_key "seats", "showtimes"
  add_foreign_key "showtimes", "movies"
  add_foreign_key "showtimes", "studios"
end
