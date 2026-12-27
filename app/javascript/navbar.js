function initNavbar() {
  const menuBtn = document.getElementById("mobile-menu-btn")
  const mobileMenu = document.getElementById("mobile-menu")

  if (menuBtn && mobileMenu) {
    if (menuBtn.dataset.bound !== "true") {
      menuBtn.dataset.bound = "true"
      menuBtn.addEventListener("click", () => {
        const isHidden = mobileMenu.classList.toggle("hidden")
        menuBtn.setAttribute("aria-expanded", String(!isHidden))
      })
    }
  }
}

function initSearchShortcut() {
  if (document.documentElement.dataset.searchShortcutBound === "true") return
  document.documentElement.dataset.searchShortcutBound = "true"

  document.addEventListener("keydown", (event) => {
    if (event.key !== "/" || event.metaKey || event.ctrlKey || event.altKey) return
    const target = event.target
    const isTyping =
      target instanceof HTMLElement &&
      (target.tagName === "INPUT" || target.tagName === "TEXTAREA" || target.isContentEditable)
    if (isTyping) return

    const searchInput = document.getElementById("movie-search")
    if (searchInput) {
      event.preventDefault()
      searchInput.focus()
    }
  })
}

document.addEventListener("turbo:load", () => {
  initNavbar()
  initSearchShortcut()
})
