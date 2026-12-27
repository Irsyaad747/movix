class ShowtimesController < ApplicationController
  SEAT_ROWS = ("A".."H").to_a
  SEAT_COLUMNS = (1..10).to_a

  before_action :require_login, except: [ :index, :show ]
  before_action :admin_only, except: [ :index, :show, :select_seats ]
  before_action :set_showtime, only: [ :show, :edit, :update, :destroy, :generate_seats, :select_seats ]

  def index
    @showtimes = Showtime.includes(:movie, :studio).from_today.chronological
  end

  def show
    @seats = @showtime.seats.order(:seat_number).to_a
  end

  def select_seats
    @seats = @showtime.seats.order(:seat_number).to_a
  end

  def new
    @showtime = Showtime.new
  end

  def create
    @showtime = Showtime.new(showtime_params)

    if @showtime.save
      redirect_to @showtime, notice: "Jadwal berhasil dibuat. Jangan lupa buat kursi untuk jadwal ini."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @showtime.update(showtime_params)
      redirect_to @showtime, notice: "Jadwal berhasil diperbarui."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @showtime.destroy
    redirect_to showtimes_path, notice: "Jadwal berhasil dihapus."
  end

  def generate_seats
    if @showtime.seats.exists?
      redirect_to @showtime, alert: "Kursi untuk jadwal ini sudah dibuat."
      return
    end

    now = Time.current
    records = SEAT_ROWS.flat_map do |row|
      SEAT_COLUMNS.map do |column|
        {
          showtime_id: @showtime.id,
          seat_number: "#{row}#{column}",
          booked: false,
          created_at: now,
          updated_at: now
        }
      end
    end

    Seat.insert_all(records)
    redirect_to @showtime, notice: "#{records.size} kursi berhasil dibuat."
  end

  private

  def set_showtime
    @showtime = Showtime.find(params[:id])
  end

  def showtime_params
    params.require(:showtime).permit(:movie_id, :studio_id, :show_date, :show_time, :price)
  end
end
