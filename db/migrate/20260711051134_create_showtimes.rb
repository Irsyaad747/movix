class CreateShowtimes < ActiveRecord::Migration[8.1]
  def change
    create_table :showtimes do |t|
      t.references :movie, null: false, foreign_key: true
      t.references :studio, null: false, foreign_key: true
      t.date :show_date
      t.time :show_time
      t.decimal :price

      t.timestamps
    end
  end
end
