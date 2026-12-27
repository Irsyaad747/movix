class StudiosController < ApplicationController
  before_action :require_login
  before_action :admin_only
  before_action :set_studio, only: [ :show, :edit, :update, :destroy ]

  def index
    @studios = Studio.order(:location, :name)
  end

  def show
  end

  def new
    @studio = Studio.new
  end

  def create
    @studio = Studio.new(studio_params)

    if @studio.save
      redirect_to @studio, notice: "Studio berhasil dibuat."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @studio.update(studio_params)
      redirect_to @studio, notice: "Studio berhasil diperbarui."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @studio.destroy
    redirect_to studios_path, notice: "Studio berhasil dihapus."
  end

  private

  def set_studio
    @studio = Studio.find(params[:id])
  end

  def studio_params
    params.require(:studio).permit(:name, :capacity, :location)
  end
end
