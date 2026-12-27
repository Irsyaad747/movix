class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :booking,
                   null: false,
                   foreign_key: true

      t.string :transaction_id

      t.decimal :amount,
                precision: 12,
                scale: 2

      t.string :payment_method

      t.string :status,
               default: "pending"

      t.datetime :paid_at

      t.timestamps
    end
  end
end
