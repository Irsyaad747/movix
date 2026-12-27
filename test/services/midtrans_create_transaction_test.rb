require "test_helper"

class MidtransCreateTransactionTest < ActiveSupport::TestCase
  test "raises a clear error when server key is missing" do
    stub_method(Midtrans, :server_key, -> { "" }) do
      error = assert_raises(Midtrans::Error) do
        Midtrans::CreateTransaction.call(bookings(:pending))
      end

      assert_match(/MIDTRANS_SERVER_KEY/, error.message)
    end
  end

  test "requests a Snap transaction and stores token and redirect url" do
    booking = bookings(:pending)
    payment = booking.payment
    captured = nil

    fake = lambda do |**kwargs|
      captured = kwargs
      {
        "token" => "snap-token-123",
        "redirect_url" => "https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-123"
      }
    end

    with_server_key do
      stub_method(Midtrans::HttpClient, :post, fake) do
        result = Midtrans::CreateTransaction.call(booking)
        assert_equal payment, result
      end
    end

    assert_equal "https://app.sandbox.midtrans.com/snap/v1/transactions", captured[:url]
    assert_equal "server-key-test", captured[:server_key]

    details = captured[:body][:transaction_details]
    assert_equal "MVX-PEND01", details[:order_id]
    assert_equal 45_000, details[:gross_amount]
    assert_equal 1, captured[:body][:item_details].first[:quantity]
    assert_equal booking.user.email, captured[:body][:customer_details][:email]

    payment.reload
    assert_equal "snap-token-123", payment.snap_token
    assert_equal "https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-123", payment.snap_redirect_url
    assert_equal "MVX-PEND01", payment.order_id
  end

  test "reuses a fresh Snap redirect url without calling Midtrans again" do
    booking = bookings(:pending)
    payment = booking.payment
    payment.update!(
      order_id: booking.booking_code,
      snap_token: "existing-token",
      snap_redirect_url: "https://app.sandbox.midtrans.com/snap/v2/vtweb/existing-token"
    )

    exploding = ->(**) { raise "HTTP should not be called" }

    with_server_key do
      stub_method(Midtrans::HttpClient, :post, exploding) do
        result = Midtrans::CreateTransaction.call(booking)
        assert_equal "https://app.sandbox.midtrans.com/snap/v2/vtweb/existing-token", result.snap_redirect_url
      end
    end
  end

  test "propagates Midtrans errors" do
    booking = bookings(:pending)
    failing = ->(**) { raise Midtrans::Error, "Midtrans membalas HTTP 500" }

    with_server_key do
      stub_method(Midtrans::HttpClient, :post, failing) do
        assert_raises(Midtrans::Error) { Midtrans::CreateTransaction.call(booking) }
      end
    end

    assert_nil booking.payment.reload.snap_token
  end

  test "refuses bookings that are not pending" do
    with_server_key do
      assert_raises(Midtrans::Error) { Midtrans::CreateTransaction.call(bookings(:paid)) }
    end
  end

  private

  def with_server_key(&block)
    stub_method(Midtrans, :server_key, -> { "server-key-test" }, &block)
  end
end
