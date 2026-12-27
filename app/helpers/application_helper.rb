module ApplicationHelper
  HARI = { 0 => "Min", 1 => "Sen", 2 => "Sel", 3 => "Rab", 4 => "Kam", 5 => "Jum", 6 => "Sab" }.freeze
  BULAN = { 1 => "Jan", 2 => "Feb", 3 => "Mar", 4 => "Apr", 5 => "Mei", 6 => "Jun", 7 => "Jul", 8 => "Agu", 9 => "Sep", 10 => "Okt", 11 => "Nov", 12 => "Des" }.freeze

  STATUS_LABELS = {
    "pending" => "Menunggu",
    "paid" => "Lunas",
    "failed" => "Gagal",
    "cancelled" => "Dibatalkan",
    "expired" => "Kedaluwarsa",
    "refunded" => "Dikembalikan"
  }.freeze

  def movie_poster_path(movie)
    path = movie.poster_path.presence || "posters/film-feature.webp"
    path.start_with?("http://", "https://") ? path : asset_path(path)
  end

  def rupiah(amount)
    number_to_currency(amount.to_i, unit: "Rp", delimiter: ".", separator: ",", precision: 0, format: "%u%n")
  end

  def runtime_label(minutes)
    return "-" if minutes.blank?

    hours, mins = minutes.to_i.divmod(60)
    parts = []
    parts << "#{hours}j" if hours.positive?
    parts << "#{mins}m" if mins.positive? || hours.zero?
    parts.join(" ")
  end

  def day_label(date)
    date == Date.current ? "Hari ini" : HARI[date.wday]
  end

  def month_label(date)
    BULAN[date.month] || date.strftime("%b")
  end

  def short_date(date)
    "#{date.day} #{BULAN[date.month]}"
  end

  def full_date(date)
    "#{HARI[date.wday]}, #{date.day} #{BULAN[date.month]} #{date.year}"
  end

  def showtime_time(showtime)
    showtime.show_time.strftime("%H:%M")
  end

  def status_label(status)
    STATUS_LABELS.fetch(status.to_s, status.to_s.capitalize)
  end

  def status_badge_class(status)
    case status.to_s
    when "paid"
      "bg-moss-soft text-moss"
    when "pending"
      "bg-amber-soft text-amber"
    else
      "bg-blush text-crimson"
    end
  end

  # Mengelompokkan kursi per baris (A, B, ...) dan mengurutkan berdasarkan nomor.
  def grouped_seats(seats)
    seats.group_by { |seat| seat.seat_number.to_s[0] }
         .transform_values { |row| row.sort_by { |seat| seat.seat_number.to_s[1..].to_i } }
         .sort_by { |row_name, _| row_name }
         .to_h
  end

  def booking_seats_label(booking)
    booking.seats.map(&:seat_number).sort.join(", ")
  end

  # Hanya izinkan tautan http(s) untuk URL dari input admin (trailer, dll).
  def safe_external_url(url)
    uri = URI.parse(url.to_s.strip)
    return nil unless uri.is_a?(URI::HTTP) && uri.host.present?

    uri.to_s
  rescue URI::InvalidURIError
    nil
  end

  def payment_method_label(method)
    return "-" if method.blank?

    {
      "qris" => "QRIS",
      "bank_transfer" => "Transfer Bank",
      "credit_card" => "Kartu Kredit",
      "gopay" => "GoPay",
      "shopeepay" => "ShopeePay",
      "cstore" => "Gerai Retail",
      "echannel" => "E-Channel",
      "akulaku" => "Akulaku",
      "kredivo" => "Kredivo"
    }.fetch(method.to_s, method.to_s.humanize)
  end
end
