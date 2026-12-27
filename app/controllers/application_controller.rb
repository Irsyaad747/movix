class ApplicationController < ActionController::Base
  helper_method :current_user, :logged_in?, :cinema_locations

  private

  def cinema_locations
    @cinema_locations ||= Studio.distinct.order(:location).pluck(:location).compact
  end

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def logged_in?
    current_user.present?
  end

  def require_login
    return if logged_in?

    session[:return_to] = request.fullpath if request.get? && request.format.html?
    redirect_to login_path, alert: "Silakan login terlebih dahulu."
  end

  def admin_only
    return if current_user&.admin?

    redirect_to root_path, alert: "Akses ditolak."
  end
end
