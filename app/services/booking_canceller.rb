class BookingCanceller
  def self.call(booking, cancel_midtrans: true)
    new(booking, cancel_midtrans: cancel_midtrans).call
  end

  def initialize(booking, cancel_midtrans:)
    @booking = booking
    @cancel_midtrans = cancel_midtrans
  end

  def call
    cancelled = false

    ActiveRecord::Base.transaction do
      @booking.lock!

      if @booking.pending?
        @booking.update!(status: "cancelled")
        @booking.payment&.update!(status: "cancelled")
        @booking.release_seats!
        cancelled = true
      end
    end

    Midtrans::CancelTransaction.call(@booking) if cancelled && @cancel_midtrans

    cancelled
  end
end
