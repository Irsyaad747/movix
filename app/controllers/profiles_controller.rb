class ProfilesController < ApplicationController
  before_action :require_login

  def show
    @user = current_user
    @bookings = current_user.bookings.includes(:payment, showtime: [ :movie, :studio ]).order(created_at: :desc)
  end
end
