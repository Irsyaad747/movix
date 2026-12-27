class SetDefaultBookedOnSeats < ActiveRecord::Migration[8.1]
  def change
    change_column_default :seats,
                          :booked,
                          false
  end
end
