class PaymentsController < ApplicationController
  before_action :require_login
  before_action :set_payment, only: [ :show ]

  def index
    @payments = payments_scope.includes(booking: [ :user, showtime: :movie ])
                              .order(created_at: :desc)
  end

  def show
    @booking = @payment.booking
  end

  def create
    booking = bookings_scope.find(params[:booking_id])

    unless booking.pending?
      redirect_to booking_path(booking), notice: "Booking ini sudah tidak menunggu pembayaran."
      return
    end

    payment = Midtrans::CreateTransaction.call(booking)
    redirect_to payment.snap_redirect_url, allow_other_host: true
  rescue Midtrans::Error => e
    Rails.logger.error("[Midtrans] #{e.class}: #{e.message}")
    redirect_to payment_booking_path(booking),
                alert: "Gagal terhubung ke Midtrans: #{e.message}"
  end

  private

  def payments_scope
    return Payment.all if current_user.admin?

    Payment.joins(:booking).where(bookings: { user_id: current_user.id })
  end

  def bookings_scope
    return Booking.all if current_user.admin?

    current_user.bookings
  end

  def set_payment
    @payment = payments_scope.find(params[:id])
  end
end
