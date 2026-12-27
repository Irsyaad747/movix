class SessionsController < ApplicationController
  def new
    redirect_to root_path if logged_in?
  end

  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)

    if user&.authenticate(params[:password].to_s)
      return_to = session[:return_to]
      reset_session
      session[:user_id] = user.id
      redirect_to return_to.presence || root_path, notice: "Login berhasil. Selamat datang, #{user.name}!"
    else
      flash.now[:alert] = "Email atau password salah."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: "Logout berhasil."
  end
end
