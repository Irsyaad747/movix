require "test_helper"

class MidtransWebhookTest < ActionDispatch::IntegrationTest
  SERVER_KEY = "integration-server-key".freeze

  def signed_payload(overrides = {})
    payload = {
      order_id: "MVX-PEND01",
      status_code: "200",
      gross_amount: "45000.00",
      transaction_status: "settlement",
      transaction_id: "txn-webhook-001",
      payment_type: "qris"
    }.merge(overrides.except(:signature_key))

    payload[:signature_key] = overrides[:signature_key] || Digest::SHA512.hexdigest(
      "#{payload[:order_id]}#{payload[:status_code]}#{payload[:gross_amount]}#{SERVER_KEY}"
    )
    payload
  end

  def post_notification(payload)
    stub_method(Midtrans, :server_key, -> { SERVER_KEY }) do
      post midtrans_notification_path, params: payload.to_json,
                                       headers: { "CONTENT_TYPE" => "application/json" }
    end
  end

  test "valid settlement notification marks booking paid without login" do
    post_notification(signed_payload)

    assert_response :ok
    booking = bookings(:pending).reload
    assert booking.paid?
    assert booking.payment.paid?
    assert_equal "txn-webhook-001", booking.payment.transaction_id
    assert_equal "qris", booking.payment.payment_method
    assert seats(:senja_c1).reload.booked?
  end

  test "valid expire notification cancels booking and releases seats" do
    post_notification(signed_payload(transaction_status: "expire", status_code: "407"))

    assert_response :ok
    assert bookings(:pending).reload.expired?
    assert bookings(:pending).payment.expired?
    assert_not seats(:senja_c1).reload.booked?
  end

  test "invalid signature is rejected with unauthorized" do
    payload = signed_payload.merge(signature_key: "a" * 128)

    post_notification(payload)

    assert_response :unauthorized
    assert bookings(:pending).reload.pending?
  end

  test "unknown order is rejected with not found" do
    post_notification(signed_payload(order_id: "MVX-TIDAKADA"))

    assert_response :not_found
  end

  test "mismatched gross amount is rejected" do
    payload = signed_payload(gross_amount: "1000.00")

    post_notification(payload)

    assert_response :unauthorized
    assert bookings(:pending).reload.pending?
  end

  test "replaying the same notification is idempotent" do
    payload = signed_payload
    post_notification(payload)
    assert_response :ok
    paid_at = payments(:pending_payment).reload.paid_at

    post_notification(payload)
    assert_response :ok
    assert_equal paid_at, payments(:pending_payment).reload.paid_at
  end

  test "webhook still rejects invalid payload shape gracefully" do
    post_notification({ order_id: "MVX-PEND01" })

    assert_response :unauthorized
  end
end
