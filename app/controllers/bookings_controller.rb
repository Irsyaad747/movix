class BookingsController < ApplicationController
  before_action :require_login
  before_action :set_booking, only: [ :show, :payment, :cancel ]

  def index
    scope = current_user.admin? ? Booking.all : current_user.bookings
    @bookings = scope.includes(:payment, :user, showtime: [ :movie, :studio ])
                     .order(created_at: :desc)
  end

  def show
    @payment = @booking.payment
    @seats = @booking.seats.order(:seat_number).to_a
  end

  def payment
    @payment = @booking.payment

    redirect_to booking_path(@booking) unless @booking.pending?
  end

  def create
    showtime = Showtime.find(params[:showtime_id])

    booking = BookingCreator.call(
      user: current_user,
      showtime: showtime,
      seat_ids: params[:seat_ids]
    )

    redirect_to payment_booking_path(booking),
                notice: "Kursi berhasil dipesan. Selesaikan pembayaran dalam 2 jam."
  rescue BookingCreator::SeatUnavailable
    redirect_to select_seats_showtime_path(showtime),
                alert: "Maaf, salah satu kursi baru saja terisi. Silakan pilih kursi lain."
  rescue BookingCreator::InvalidSelection
    redirect_to select_seats_showtime_path(showtime),
                alert: "Pilih 1 sampai 4 kursi yang tersedia."
  end

  def cancel
    if BookingCanceller.call(@booking)
      redirect_to booking_path(@booking), notice: "Booking dibatalkan dan kursi sudah dilepas."
    else
      redirect_to booking_path(@booking), alert: "Booking ini tidak dapat dibatalkan."
    end
  end

  private

  def set_booking
    scope = current_user.admin? ? Booking.all : current_user.bookings
    @booking = scope.find(params[:id])
  end
end
