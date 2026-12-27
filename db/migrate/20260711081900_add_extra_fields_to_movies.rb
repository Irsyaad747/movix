class AddExtraFieldsToMovies < ActiveRecord::Migration[8.1]
  def change
    add_column :movies, :imdb_rating, :decimal
    add_column :movies, :trailer_url, :string
    add_column :movies, :status, :string
  end
end
