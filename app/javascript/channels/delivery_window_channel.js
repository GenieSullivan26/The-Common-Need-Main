import consumer from "channels/consumer"

const shiftCodeEl = document.getElementById("banner-shift-code")
const rawShiftCode = shiftCodeEl ? shiftCodeEl.textContent.replace("SHIFT #", "").trim() : "OAK-409"

consumer.subscriptions.create(
  { channel: "DeliveryWindowChannel", shift_code: rawShiftCode || "OAK-409" },
  {
    received(data) {
      if (!data) return
      const headline = document.getElementById("banner-window-headline")
      const expandedTitle = document.getElementById("expanded-window-title")
      const expandedStops = document.getElementById("expanded-stops-away")
      const stop3Window = document.getElementById("member-stop-3-window")
      const milestone3 = document.getElementById("milestone-step-3")

      if (headline && data.window_headline) headline.textContent = data.window_headline
      if (expandedTitle && data.expanded_window_title) expandedTitle.textContent = data.expanded_window_title
      if (expandedStops && data.expanded_stops_away) expandedStops.textContent = data.expanded_stops_away
      if (stop3Window && data.narrowed_window) stop3Window.textContent = data.narrowed_window
      if (milestone3 && data.narrowed) {
        milestone3.textContent = "3. Next Stop ✓"
        milestone3.style.background = "var(--lime-primary)"
        milestone3.style.color = "var(--bg-outer)"
        milestone3.style.fontWeight = "800"
      }
    }
  }
)
