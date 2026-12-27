require "test_helper"

class BookingFlowTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:customer)
    @showtime = showtimes(:today_niskala)
    @available = @showtime.seats.where(booked: false).order(:seat_number).to_a
  end

  test "signed in user can view the seat map" do
    sign_in_as @user

    get select_seats_showtime_path(@showtime)

    assert_response :success
    assert_includes response.body, "Pilih kursi"
    assert_includes response.body, "A3"
    assert_select "button.seat[data-seat-id]", count: 5
    assert_select "span.seat.booked", count: 3
  end

  test "successful booking creates pending booking and redirects to payment page" do
    sign_in_as @user
    seat_ids = @available.first(2).map(&:id)

    assert_difference -> { Booking.count } => 1, -> { Payment.count } => 1 do
      post bookings_path, params: { showtime_id: @showtime.id, seat_ids: seat_ids }
    end

    booking = Booking.order(:id).last
    assert booking.pending?
    assert_equal @user, booking.user
    assert_equal 100_000, booking.total_price
    assert_redirected_to payment_booking_path(booking)
    assert @available.first(2).all? { |seat| seat.reload.booked? }

    follow_redirect!
    assert_response :success
    assert_includes response.body, "Bayar sekarang"
    assert_includes response.body, "Niskala: Cahaya di Ujung Dunia"
  end

  test "booking without seats is rejected" do
    sign_in_as @user

    assert_no_difference -> { Booking.count } do
      post bookings_path, params: { showtime_id: @showtime.id, seat_ids: [] }
    end

    assert_redirected_to select_seats_showtime_path(@showtime)
  end

  test "booking more than four seats is rejected" do
    sign_in_as @user

    assert_no_difference -> { Booking.count } do
      post bookings_path, params: { showtime_id: @showtime.id, seat_ids: @available.map(&:id) }
    end

    assert_redirected_to select_seats_showtime_path(@showtime)
    assert @available.all? { |seat| !seat.reload.booked? }
  end

  test "booking an already booked seat is rejected" do
    sign_in_as @user

    assert_no_difference -> { Booking.count } do
      post bookings_path, params: { showtime_id: @showtime.id, seat_ids: [ seats(:niskala_a1).id ] }
    end

    assert_redirected_to select_seats_showtime_path(@showtime)
  end

  test "booking seats from another showtime is rejected" do
    sign_in_as @user

    assert_no_difference -> { Booking.count } do
      post bookings_path, params: { showtime_id: @showtime.id, seat_ids: [ seats(:senja_c2).id ] }
    end

    assert_redirected_to select_seats_showtime_path(@showtime)
    assert_not seats(:senja_c2).reload.booked?
  end

  test "guest cannot create a booking" do
    assert_no_difference -> { Booking.count } do
      post bookings_path, params: { showtime_id: @showtime.id, seat_ids: [ @available.first.id ] }
    end

    assert_redirected_to login_path
  end

  test "payment create redirects to Midtrans Snap redirect url" do
    sign_in_as @user
    booking = bookings(:pending)
    fake_result = Struct.new(:snap_redirect_url).new("https://app.sandbox.midtrans.com/snap/v2/vtweb/token-abc")

    stub_method(Midtrans::CreateTransaction, :call, ->(_booking) { fake_result }) do
      post payments_path, params: { booking_id: booking.id }
    end

    assert_redirected_to "https://app.sandbox.midtrans.com/snap/v2/vtweb/token-abc"
  end

  test "payment create shows friendly error when Midtrans fails" do
    sign_in_as @user
    booking = bookings(:pending)
    failure = ->(_) { raise Midtrans::Error, "Midtrans sedang gangguan." }

    stub_method(Midtrans::CreateTransaction, :call, failure) do
      post payments_path, params: { booking_id: booking.id }
    end

    assert_redirected_to payment_booking_path(booking)
    follow_redirect!
    assert_includes response.body, "Gagal terhubung ke Midtrans"
    assert booking.reload.pending?
  end

  test "payment create refuses bookings that are not pending" do
    sign_in_as @user

    post payments_path, params: { booking_id: bookings(:paid).id }

    assert_redirected_to booking_path(bookings(:paid))
  end

  test "payment page redirects away from non-pending bookings" do
    sign_in_as @user

    get payment_booking_path(bookings(:paid))

    assert_redirected_to booking_path(bookings(:paid))
  end

  test "ticket page shows paid ticket with status and seat labels" do
    sign_in_as @user

    get booking_path(bookings(:paid))

    assert_response :success
    assert_includes response.body, "MVX-PAID01"
    assert_includes response.body, "A1, A2"
    assert_includes response.body, "Lunas"
  end

  test "cancel pending booking releases seats and marks payment cancelled" do
    sign_in_as @user
    booking = bookings(:pending)

    post cancel_booking_path(booking)

    assert_redirected_to booking_path(booking)
    assert booking.reload.cancelled?
    assert booking.payment.reload.cancelled?
    assert_not seats(:senja_c1).reload.booked?
  end

  test "paid booking cannot be cancelled" do
    sign_in_as @user
    booking = bookings(:paid)

    post cancel_booking_path(booking)

    assert_redirected_to booking_path(booking)
    assert booking.reload.paid?
    assert seats(:niskala_a1).reload.booked?
  end

  test "state changes are POST only" do
    sign_in_as @user

    get cancel_booking_path(bookings(:pending))
    assert_response :not_found

    get "/payments/success"
    assert_response :not_found

    get "/payments/#{payments(:pending_payment).id}/success"
    assert_response :not_found

    assert bookings(:pending).reload.pending?
  end

  test "customer cannot access or mutate another customer's booking (IDOR)" do
    sign_in_as users(:other)
    booking = bookings(:pending)

    get booking_path(booking)
    assert_response :not_found

    get payment_booking_path(booking)
    assert_response :not_found

    post cancel_booking_path(booking)
    assert_response :not_found
    assert booking.reload.pending?
    assert seats(:senja_c1).reload.booked?

    post payments_path, params: { booking_id: booking.id }
    assert_response :not_found
  end

  test "customer booking list and payment history only include own records" do
    sign_in_as users(:other)

    get bookings_path
    assert_response :success
    assert_includes response.body, "MVX-OTHER1"
    assert_not_includes response.body, "MVX-PEND01"
    assert_not_includes response.body, "MVX-PAID01"

    get payments_path
    assert_response :success
    assert_includes response.body, "MVX-OTHER1"
    assert_not_includes response.body, "MVX-PEND01"
    assert_not_includes response.body, "MVX-PAID01"

    get payment_path(payments(:pending_payment))
    assert_response :not_found
  end

  test "admin can view any booking and payment" do
    sign_in_as users(:admin)

    get booking_path(bookings(:pending))
    assert_response :success

    get payments_path
    assert_response :success
    assert_includes response.body, "MVX-PEND01"
    assert_includes response.body, "MVX-OTHER1"

    get payment_path(payments(:pending_payment))
    assert_response :success
  end
end
