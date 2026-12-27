class RegistrationsController < ApplicationController
  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    @user.role = :customer

    if @user.save
      return_to = session[:return_to]
      reset_session
      session[:user_id] = @user.id
      redirect_to return_to.presence || root_path, notice: "Registrasi berhasil. Selamat datang di Movix!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end
end
