import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["searchInput", "pill", "orgCard", "emptyState", "countLabel", "sortSelect"]
  static values = {
    activeCategory: { type: String, default: "all" }
  }

  connect() {
    this.applyFilters()
  }

  filterByPill(event) {
    const button = event.currentTarget
    const category = button.dataset.orgCategory || "all"
    this.activeCategoryValue = category

    this.pillTargets.forEach((pill) => {
      pill.classList.toggle("active", pill === button)
    })

    this.applyFilters()
  }

  search() {
    this.applyFilters()
  }

  sort() {
    this.applyFilters()
  }

  resetFilters() {
    this.activeCategoryValue = "all"
    if (this.hasSearchInputTarget) {
      this.searchInputTarget.value = ""
    }
    this.pillTargets.forEach((pill) => {
      pill.classList.toggle("active", (pill.dataset.orgCategory || "") === "all")
    })
    this.applyFilters()
  }

  applyFilters() {
    const activeCat = this.activeCategoryValue || "all"
    const query = this.hasSearchInputTarget
      ? (this.searchInputTarget.value || "").toLowerCase().trim()
      : ""
    const sortBy = this.hasSortSelectTarget ? this.sortSelectTarget.value : "featured"

    const cards = this.orgCardTargets
    if (!cards.length) return

    let visibleCount = 0
    cards.forEach((card) => {
      const cats = (card.dataset.orgCategories || "").split(",").filter(Boolean)
      const haystack = (card.dataset.orgSearch || card.textContent || "").toLowerCase()
      const catMatch = activeCat === "all" || cats.includes(activeCat)
      const queryMatch = !query || haystack.includes(query)
      const visible = catMatch && queryMatch
      card.style.display = visible ? "" : "none"
      if (visible) visibleCount += 1
    })

    if (sortBy && sortBy !== "featured") {
      const parent = cards[0].parentElement
      if (parent) {
        const sorted = [...cards].sort((a, b) => {
          if (sortBy === "rating") {
            return parseFloat(b.dataset.orgRating || "0") - parseFloat(a.dataset.orgRating || "0")
          }
          if (sortBy === "distance") {
            return parseFloat(a.dataset.orgDistance || "99") - parseFloat(b.dataset.orgDistance || "99")
          }
          if (sortBy === "events") {
            return parseInt(b.dataset.orgEventsCount || "0", 10) - parseInt(a.dataset.orgEventsCount || "0", 10)
          }
          return 0
        })
        sorted.forEach((el) => parent.appendChild(el))
      }
    }

    if (this.hasCountLabelTarget) {
      this.countLabelTarget.textContent = `${visibleCount} ${visibleCount === 1 ? "Collective" : "Collectives"}`
    }
    if (this.hasEmptyStateTarget) {
      this.emptyStateTarget.classList.toggle("hidden", visibleCount > 0)
    }
  }
}
