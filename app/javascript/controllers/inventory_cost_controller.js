import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container", "template", "quantity", "totalAmount", "unitCost"]

  add(event) {
    event.stopPropagation()
    const index = Date.now().toString()
    const html = this.templateTarget.innerHTML.replaceAll("NEW_RECORD", index)
    this.containerTarget.insertAdjacentHTML("beforeend", html)
    this.calculate()
  }

  remove(event) {
    event.stopPropagation()
    event.currentTarget.closest("[data-inventory-cost-expense-row]")?.remove()
    this.calculate()
  }

  calculate() {
    if (this.totalAmountTarget.value === "") {
      this.unitCostTarget.readOnly = false
      return
    }

    this.unitCostTarget.readOnly = true
    const total = Number(this.totalAmountTarget.value)
    const quantity = Number(this.quantityTarget.value)
    if (!Number.isFinite(total) || !Number.isFinite(quantity) || total <= 0 || quantity <= 0) {
      this.unitCostTarget.value = ""
      return
    }

    const expenses = [...this.containerTarget.querySelectorAll("[data-expense-amount]")]
      .reduce((sum, field) => sum + (Number(field.value) || 0), 0)

    // this.unitCostTarget.value = (total / quantity - expenses).toFixed(3)
    this.unitCostTarget.value = ((total + expenses) / quantity).toFixed(3)
  }
}
