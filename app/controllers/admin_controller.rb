class AdminController < ApplicationController
  before_action :require_login
  before_action :admin_only

  def dashboard
    @movies = Movie.count
    @users = User.count
    @bookings = Booking.count
    @revenue = Booking.where(status: "paid").sum(:total_price)
    @recent_bookings = Booking.includes(:user, :payment, showtime: :movie).order(created_at: :desc).limit(5)
  end

  def movies
    @movies = Movie.order(:id).to_a
  end
end
