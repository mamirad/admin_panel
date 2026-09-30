import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    // this.element.textContent = "Hello World!"
  }
   push() {
    window.history.pushState({}, "", this.element.href)
  }
  replace() {
    window.history.replaceState({}, "", this.element.href)
  }
}
