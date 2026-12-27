class MoviesController < ApplicationController
  before_action :require_login, except: [ :index, :show ]
  before_action :admin_only, except: [ :index, :show ]
  before_action :set_movie, only: [ :show, :edit, :update, :destroy ]

  def index
    @locations = cinema_locations.presence || [ "Setiabudi" ]
    @location = @locations.include?(params[:location]) ? params[:location] : @locations.first

    @dates = (Date.current..(Date.current + 5.days)).to_a
    @selected_date = parse_date(params[:date]) || @dates.first
    @selected_date = @dates.first unless @dates.include?(@selected_date)

    @genres = Movie.distinct.order(:genre).pluck(:genre).compact
    @selected_genre = params[:genre].presence
    @search = params[:q].to_s.strip

    @featured_movie = Movie.now_showing.order(:id).first || Movie.order(:id).first
    @movies = filtered_movies

    @showtimes_by_movie = Showtime.includes(:studio)
                                  .joins(:studio)
                                  .where(show_date: @selected_date, studios: { location: @location })
                                  .chronological
                                  .group_by(&:movie_id)

    @featured_showtime = @featured_movie && @showtimes_by_movie[@featured_movie.id]&.first
  end

  def show
    @showtimes = @movie.showtimes.includes(:studio).from_today.chronological
    @showtimes_by_date = @showtimes.group_by(&:show_date)
  end

  def new
    @movie = Movie.new
  end

  def create
    @movie = Movie.new(movie_params)

    if @movie.save
      redirect_to @movie, notice: "Film berhasil ditambahkan."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @movie.update(movie_params)
      redirect_to @movie, notice: "Film berhasil diperbarui."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @movie.destroy
    redirect_to movies_path, notice: "Film berhasil dihapus."
  end

  private

  def set_movie
    @movie = Movie.find(params[:id])
  end

  def filtered_movies
    movies = Movie.order(:id).to_a
    movies = movies.reject { |movie| movie.id == @featured_movie&.id }
    movies = movies.select { |movie| movie.genre == @selected_genre } if @selected_genre.present?
    movies = movies.select { |movie| movie.title.downcase.include?(@search.downcase) } if @search.present?
    movies.sort_by { |movie| [ movie.now_showing? ? 0 : 1, movie.id ] }
  end

  def parse_date(value)
    Date.parse(value.to_s) if value.present?
  rescue ArgumentError
    nil
  end

  def movie_params
    params.require(:movie).permit(
      :title, :genre, :duration, :description, :release_date, :imdb_rating,
      :trailer_url, :status, :poster_path, :tagline, :age_rating
    )
  end
end
