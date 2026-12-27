class AddUniqueIndexToPayments < ActiveRecord::Migration[8.1]
  def change
    add_index :payments,
              :transaction_id,
              unique: true
  end
end
