require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  test "transaction id and order id must be unique when present" do
    payment = Payment.new(
      booking: bookings(:pending),
      order_id: payments(:paid_payment).order_id,
      transaction_id: payments(:paid_payment).transaction_id,
      amount: 1000
    )

    assert_not payment.valid?
    assert payment.errors[:order_id].any?
    assert payment.errors[:transaction_id].any?
  end

  test "allows multiple pending payments without order id" do
    first = Payment.new(booking: bookings(:pending), amount: 1000, status: "pending")
    second = Payment.new(booking: bookings(:pending), amount: 1000, status: "pending")

    assert first.valid?
    assert second.valid?
  end

  test "requires positive amount" do
    payment = Payment.new(booking: bookings(:pending), amount: 0)
    assert_not payment.valid?
  end
end
