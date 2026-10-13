import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container", "template"]

  add() {
    const index = Date.now().toString()
    const html = this.templateTarget.innerHTML.replaceAll("NEW_RECORD", index)
    this.containerTarget.insertAdjacentHTML("beforeend", html)
  }

  remove(event) {
    event.currentTarget.closest("[data-production-input-row]")?.remove()
  }
}
