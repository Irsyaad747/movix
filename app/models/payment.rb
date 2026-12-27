class Payment < ApplicationRecord
  belongs_to :booking

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :transaction_id, uniqueness: true, allow_nil: true
  validates :order_id, uniqueness: true, allow_nil: true

  enum :status, {
    pending: "pending",
    paid: "paid",
    failed: "failed",
    expired: "expired",
    cancelled: "cancelled",
    refunded: "refunded"
  }
end
