class MidtransController < ApplicationController
  # Webhook dipanggil server Midtrans tanpa session/CSRF.
  # Keaslian request diverifikasi lewat signature SHA512 di NotificationHandler.
  skip_before_action :verify_authenticity_token

  def notification
    Midtrans::NotificationHandler.call(request.request_parameters)

    head :ok
  rescue Midtrans::InvalidSignature, Midtrans::InvalidAmount
    head :unauthorized
  rescue Midtrans::UnknownOrder
    head :not_found
  rescue Midtrans::Error => e
    Rails.logger.error("[Midtrans webhook] #{e.class}: #{e.message}")
    head :internal_server_error
  end
end
