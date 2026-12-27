require "test_helper"

class MidtransNotificationHandlerTest < ActiveSupport::TestCase
  SERVER_KEY = "test-server-key".freeze

  def build_payload(overrides = {})
    payload = {
      order_id: "MVX-PEND01",
      status_code: "200",
      gross_amount: "45000.00",
      transaction_status: "settlement",
      transaction_id: "txn-notif-001",
      payment_type: "qris"
    }.merge(overrides.except(:signature_key))

    payload[:signature_key] = overrides[:signature_key] || Digest::SHA512.hexdigest(
      "#{payload[:order_id]}#{payload[:status_code]}#{payload[:gross_amount]}#{SERVER_KEY}"
    )
    payload
  end

  def handle(payload)
    stub_method(Midtrans, :server_key, -> { SERVER_KEY }) do
      Midtrans::NotificationHandler.call(payload)
    end
  end

  test "settlement marks booking and payment as paid" do
    payment = handle(build_payload)

    assert payment.paid?
    assert_equal "txn-notif-001", payment.transaction_id
    assert_equal "qris", payment.payment_method
    assert_not_nil payment.paid_at
    assert bookings(:pending).reload.paid?
  end

  test "capture with accept fraud status marks as paid" do
    payment = handle(build_payload(transaction_status: "capture", fraud_status: "accept"))

    assert payment.paid?
    assert bookings(:pending).reload.paid?
  end

  test "capture with challenge fraud status stays pending" do
    payment = handle(build_payload(transaction_status: "capture", fraud_status: "challenge"))

    assert payment.pending?
    assert bookings(:pending).reload.pending?
  end

  test "pending notification keeps everything pending" do
    payment = handle(build_payload(transaction_status: "pending", status_code: "201"))

    assert payment.pending?
    assert bookings(:pending).reload.pending?
    assert seats(:senja_c1).reload.booked?
  end

  test "deny cancels booking, fails payment, and releases seats" do
    payment = handle(build_payload(transaction_status: "deny"))

    assert_equal "failed", payment.status
    assert bookings(:pending).reload.cancelled?
    assert_not seats(:senja_c1).reload.booked?
  end

  test "expire expires booking, expires payment, and releases seats" do
    payment = handle(build_payload(transaction_status: "expire"))

    assert payment.expired?
    assert bookings(:pending).reload.expired?
    assert_not seats(:senja_c1).reload.booked?
  end

  test "refund marks payment refunded and releases seats" do
    payment = handle(build_payload(transaction_status: "refund"))

    assert payment.refunded?
    assert bookings(:pending).reload.cancelled?
    assert_not seats(:senja_c1).reload.booked?
  end

  test "rejects invalid signature without changing data" do
    payload = build_payload.merge(signature_key: "0" * 128)

    assert_raises(Midtrans::InvalidSignature) { handle(payload) }
    assert bookings(:pending).reload.pending?
    assert seats(:senja_c1).reload.booked?
  end

  test "rejects tampered gross amount" do
    payload = build_payload(gross_amount: "1.00")
    payload[:signature_key] = Digest::SHA512.hexdigest("MVX-PEND012001.00#{SERVER_KEY}")

    assert_raises(Midtrans::InvalidAmount) { handle(payload) }
    assert bookings(:pending).reload.pending?
  end

  test "rejects unknown order id" do
    payload = build_payload(order_id: "MVX-NOPE99")

    assert_raises(Midtrans::UnknownOrder) { handle(payload) }
  end

  test "is idempotent when the same paid notification arrives twice" do
    payload = build_payload
    first = handle(payload)
    paid_at = first.paid_at

    assert_no_difference -> { Booking.count } do
      handle(payload)
    end

    assert first.reload.paid?
    assert_equal paid_at, first.paid_at
    assert bookings(:pending).reload.paid?
  end

  test "a late deny notification cannot downgrade a paid booking" do
    handle(build_payload)
    payment = handle(build_payload(transaction_status: "deny", status_code: "202"))

    assert payment.paid?
    assert bookings(:pending).reload.paid?
    assert seats(:senja_c1).reload.booked?
  end
end
