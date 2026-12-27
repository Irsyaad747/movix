const MAX_SEATS = 4

function formatRupiah(amount) {
  return new Intl.NumberFormat("id-ID").format(amount)
}

function initSeatSelection() {
  const form = document.getElementById("booking-form")
  const seats = document.querySelectorAll(".seat[data-seat-id]")
  if (!form || seats.length === 0) return

  const pricePerSeat = Number(form.dataset.price || 0)
  const countEl = document.getElementById("selected-seats-count")
  const totalEl = document.getElementById("total-price")
  const listEl = document.getElementById("selected-seats-list")
  const submitBtn = document.getElementById("booking-submit")
  const hintEl = document.getElementById("seat-limit-hint")
  const selected = new Map()

  function sync() {
    const seatsSelected = Array.from(selected.values())
    const count = seatsSelected.length

    if (countEl) countEl.textContent = String(count)
    if (totalEl) totalEl.textContent = formatRupiah(count * pricePerSeat)
    if (listEl) {
      listEl.textContent =
        count > 0
          ? seatsSelected
              .map((seat) => seat.number)
              .sort((a, b) => a.localeCompare(b, "id", { numeric: true }))
              .join(", ")
          : "Belum ada kursi dipilih"
    }
    if (submitBtn) submitBtn.disabled = count === 0
    if (hintEl) hintEl.classList.toggle("hidden", count < MAX_SEATS)

    form.querySelectorAll("input[name='seat_ids[]']").forEach((input) => input.remove())
    seatsSelected.forEach((seat) => {
      const input = document.createElement("input")
      input.type = "hidden"
      input.name = "seat_ids[]"
      input.value = String(seat.id)
      form.appendChild(input)
    })
  }

  seats.forEach((seat) => {
    seat.addEventListener("click", () => {
      const id = seat.dataset.seatId
      const number = seat.dataset.seatNumber || seat.textContent.trim()

      if (selected.has(id)) {
        selected.delete(id)
        seat.classList.remove("selected")
        seat.setAttribute("aria-pressed", "false")
      } else {
        if (selected.size >= MAX_SEATS) {
          if (hintEl) hintEl.classList.remove("hidden")
          return
        }
        selected.set(id, { id, number })
        seat.classList.add("selected")
        seat.setAttribute("aria-pressed", "true")
      }

      sync()
    })
  })

  sync()
}

document.addEventListener("turbo:load", initSeatSelection)
