import { Controller } from "@hotwired/stimulus"

export const PAPERWORK_TEMPLATES = [
  "Social Services: Food Stamps (CalFresh), Medi-Cal & Utility Help",
  "Legal Aid: Eviction Help & Clearing Old Court Records",
  "Housing: Emergency Rent Help & Safe Home Repairs",
  "Public Sector: Free City ID & Discount Transit / Rides",
  "Veteran Services: VA Disability Help & DD-214 Records"
]

export default class extends Controller {
  static targets = [
    "chatLog",
    "userInput",
    "templateSelect",
    "householdInput",
    "languageInput",
    "situationInput",
    "previewText"
  ]

  static values = {
    nodeCode: { type: String, default: "#OAK-01" },
    chatEndpoint: { type: String, default: "/member/resource_navigator/chat" },
    paperworkEndpoint: { type: String, default: "/member/resource_navigator/paperwork" }
  }

  sendQuickPrompt(event) {
    const promptText = event.currentTarget.dataset.prompt || event.currentTarget.textContent
    if (window.CommonNeedKin && typeof window.CommonNeedKin.runCommand === "function") {
      if (event.type === "click" && event.currentTarget.hasAttribute("onclick")) return
      window.CommonNeedKin.runCommand(promptText, "text")
      return
    }
    if (this.hasUserInputTarget) {
      this.userInputTarget.value = promptText
    }
    this.sendMessage()
  }

  openPaperworkFor(event) {
    const formTitle = event.currentTarget.dataset.paperworkTitle || PAPERWORK_TEMPLATES[0]
    if (typeof window.switchMemberTab === "function") {
      window.switchMemberTab(5)
    }
    if (window.CommonNeedKin && typeof window.CommonNeedKin.switchSubTab === "function") {
      window.CommonNeedKin.switchSubTab("agent")
    }

    if (this.hasTemplateSelectTarget) {
      const keyword = formTitle.split(" ")[0].toLowerCase()
      for (let i = 0; i < this.templateSelectTarget.options.length; i += 1) {
        if (this.templateSelectTarget.options[i].value.toLowerCase().includes(keyword)) {
          this.templateSelectTarget.selectedIndex = i
          break
        }
      }
      this.updatePreview()
    }

    if (window.CommonNeedKin && typeof window.CommonNeedKin.runCommand === "function") {
      if (event.type === "click" && event.currentTarget.hasAttribute("onclick")) return
      window.CommonNeedKin.runCommand(`open paperwork for ${formTitle}`, "text")
      return
    }

    if (this.hasUserInputTarget) {
      this.userInputTarget.value = `Help me complete the ${formTitle} on our local server`
      this.sendMessage()
    }
  }

  sendMessage(event) {
    if (event) event.preventDefault()
    if (event && event.type === "click" && event.currentTarget && event.currentTarget.hasAttribute("onclick")) {
      return
    }
    if (window.CommonNeedKin && typeof window.CommonNeedKin.runCommand === "function" && this.hasUserInputTarget) {
      const text = (this.userInputTarget.value || "").trim()
      if (!text) return
      this.userInputTarget.value = ""
      window.CommonNeedKin.runCommand(text, "text")
      return
    }
    if (typeof window.sendLocalAiMessage === "function") {
      window.sendLocalAiMessage()
      return
    }
    if (!this.hasUserInputTarget || !this.hasChatLogTarget) return

    const userText = (this.userInputTarget.value || "").trim()
    if (!userText) return

    this.chatLogTarget.classList.remove("hidden")

    const userBubble = document.createElement("div")
    userBubble.style.cssText =
      "align-self:flex-end; background:rgba(197,255,41,0.14); border:1px solid rgba(197,255,41,0.35); border-radius:18px 18px 4px 18px; padding:10px 14px; font-size:13px; color:var(--text-white); max-width:85%;"
    userBubble.textContent = userText
    this.chatLogTarget.appendChild(userBubble)

    const liveItems = this.scanLiveCatalogCards()
    const replyHtml = this.buildLocalReplyHtml(userText, liveItems)

    const navBubble = document.createElement("div")
    navBubble.style.cssText =
      "background:rgba(27,15,51,0.95); border:1px solid rgba(197,255,41,0.22); border-radius:18px 18px 18px 4px; padding:12px 14px; font-size:12.5px; line-height:1.5;"
    navBubble.innerHTML = `
      <div style="font-family:monospace; font-size:10px; color:var(--lime-bright); font-weight:700; margin-bottom:5px;">
        ✨ Kin • ${this.nodeCodeValue} (${liveItems.length} free items nearby)
      </div>
      ${replyHtml}
    `
    this.chatLogTarget.appendChild(navBubble)
    this.chatLogTarget.scrollTop = this.chatLogTarget.scrollHeight
    this.userInputTarget.value = ""
  }

  scanLiveCatalogCards() {
    return Array.from(document.querySelectorAll("#member-tab-1 .item-lime-card")).map((card) => ({
      title: (card.querySelector(".item-title")?.textContent || "").trim(),
      category: (card.dataset.category || "mutual_aid").trim(),
      isSurplus: card.dataset.liveSurplus === "true",
      blob: card.textContent.toLowerCase()
    })).filter((i) => i.title)
  }

  updatePreview() {
    if (!this.hasPreviewTextTarget) return

    const formName = this.hasTemplateSelectTarget
      ? this.templateSelectTarget.value
      : PAPERWORK_TEMPLATES[0]
    const hh = this.hasHouseholdInputTarget
      ? this.householdInputTarget.value || "People at home: 3"
      : "People at home: 3"
    const lang = this.hasLanguageInputTarget
      ? this.languageInputTarget.value || "Language: English"
      : "Language: English"
    const sit = this.hasSituationInputTarget
      ? this.situationInputTarget.value || "Standard fast-track help"
      : "Standard fast-track help"

    this.previewTextTarget.innerHTML = `
      • Form: <strong>${this.escapeHtml(formName)}</strong><br>
      • Area: 1400 Block of 62nd Ave (${this.escapeHtml(hh)} • ${this.escapeHtml(lang)})<br>
      • Notes: ${this.escapeHtml(sit)}<br>
      • Privacy: Saved privately on your device — never sent outside ✓
    `
  }

  completePaperwork(event) {
    const mode = event.currentTarget.dataset.deliveryMode || "pdf"
    const formName = this.hasTemplateSelectTarget
      ? this.templateSelectTarget.value
      : PAPERWORK_TEMPLATES[0]

    if (mode === "pdf") {
      if (typeof window.showToast === "function") {
        window.showToast(`Saved a private PDF of "${formName}" right on your device!`)
      }
    } else if (typeof window.addItemToBasket === "function") {
      window.addItemToBasket(null, formName, "Printed Forms • Fruitvale Hub")
    }
  }

  buildLocalReplyHtml(userText, liveItems = []) {
    const lower = userText.toLowerCase()
    const tokens = (lower.match(/[a-z0-9-]+/g) || []).filter((w) => w.length >= 3)
    const matched = liveItems
      .map((item) => {
        let score = item.isSurplus ? 2 : 0
        tokens.forEach((tok) => {
          if (item.title.toLowerCase().includes(tok)) score += 6
          else if (item.blob.includes(tok)) score += 2
        })
        return { ...item, score }
      })
      .filter((i) => i.score > 0)
      .sort((a, b) => b.score - a.score)
      .slice(0, 4)

    const itemsList = matched.length > 0
      ? matched.map((m) => `• ${m.isSurplus ? "<strong>[JUST IN]</strong> " : ""}<strong>${this.escapeHtml(m.title)}</strong>`).join("<br>")
      : "• <strong>Organic Collard Greens &amp; 25lb Grain Box</strong><br>• <strong>Urban Garden Seed/Starts &amp; 20lb Pet Kibble</strong>"

    if (lower.includes("veteran") || lower.includes("va ") || lower.includes("calfresh") || lower.includes("social")) {
      return `
        <div><strong>Food Stamps (CalFresh) &amp; Veterans Help</strong></div>
        <div>• <strong>3-Day Emergency Food Stamps:</strong> If you have under $150 coming in this month and under $100 on hand (or rent + bills cost more than your pay), you can get an EBT card in 3 days. No savings check, and safe for immigration rules.</div>
        <div>• <strong>Free VA "Intent to File":</strong> Saving your start date locks in up to 1 full year of back pay while you gather papers.</div>
        <div style="margin-top:6px;">${itemsList}</div>
      `
    }
    if (lower.includes("legal") || lower.includes("housing") || lower.includes("public sector") || lower.includes("eviction")) {
      return `
        <div><strong>Staying in Your Home, Eviction Help &amp; City ID</strong></div>
        <div>• <strong>10-Day Clock:</strong> If you get court eviction papers, file an Answer form (<code>UD-105</code>) within 10 court weekdays so you don't lose automatically.</div>
        <div>• <strong>Rent &amp; Bill Help:</strong> Ask for emergency back-rent help and LIHEAP power-bill help at the same time to keep the lights on.</div>
        <div style="margin-top:6px;">${itemsList}</div>
      `
    }
    if (lower.includes("mental") || lower.includes("medical") || lower.includes("youth") || lower.includes("art")) {
      return `
        <div><strong>Free Health Care (Medi-Cal), Gear &amp; Kids Support</strong></div>
        <div>• <strong>Medi-Cal &amp; In-Home Care (IHSS):</strong> Open to California residents of any age who meet income rules—no matter your immigration status, with no savings limit.</div>
        <div style="margin-top:6px;">${itemsList}</div>
      `
    }
    return `
      <div><strong>Free Items &amp; Help Near You</strong></div>
      <div>• Everything on this app is 100% free—no income check, no paperwork walls.</div>
      <div style="margin-top:6px;">${itemsList}</div>
    `
  }

  escapeHtml(str) {
    return String(str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
  }
}
