import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['searchInput', 'couponInput']

  connect() {
    this.element.querySelectorAll('input').forEach((input) => {
      if (input.dataset.posTarget === 'searchInput') {
        input.focus()
      }
    })
  }

  scanOrSearch(event) {
    if (event.key !== 'Enter') return
    event.preventDefault()
    const rawValue = this.searchInputTarget.value.trim()
    if (!rawValue) return

    const prefixMatch = rawValue.match(/^(\d+)\*/)
    const quantity = prefixMatch ? Number(prefixMatch[1]) : 1
    const code = prefixMatch ? rawValue.replace(prefixMatch[0], '') : rawValue

    this.submitAction('/pos/add_item', { code, quantity })
    this.searchInputTarget.value = ''
  }

  search(event) {
    const key = event.key
    if (['Enter', 'ArrowUp', 'ArrowDown', 'Escape'].includes(key)) {
      return
    }
  }

  addQuickProduct(event) {
    const itemId = event.currentTarget.dataset.itemId
    this.submitAction('/pos/add_item', { item_id: itemId, quantity: 1 })
  }

  incrementLine(event) {
    this.submitAction('/pos/increment', { item_id: event.currentTarget.dataset.itemId })
  }

  decrementLine(event) {
    this.submitAction('/pos/decrement', { item_id: event.currentTarget.dataset.itemId })
  }

  changeQty(event) {
    this.submitAction('/pos/set_qty', { item_id: event.currentTarget.dataset.itemId, quantity: event.currentTarget.value })
  }

  removeFromCart(event) {
    this.submitAction('/pos/remove_item', { item_id: event.currentTarget.dataset.itemId })
  }

  undoLastRemove() {
    this.submitAction('/pos/undo_remove')
  }

  clearCart() {
    this.submitAction('/pos/clear', {}, 'delete')
  }

  selectCustomer(event) {
    const customerId = event.currentTarget.value
    this.submitAction('/pos/set_customer', { customer_id: customerId })
  }

  applyCoupon() {
    this.submitAction('/pos/apply_coupon', { code: this.couponInputTarget.value })
  }

  pay() {
    this.element.querySelector('button[type="button"]').click()
  }

  async submitAction(url, payload = {}, method = 'post') {
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    const params = new URLSearchParams()
    Object.entries(payload).forEach(([key, value]) => {
      params.append(key, value)
    })
    if (token) params.append('authenticity_token', token)

    try {
      const response = await fetch(url, {
        method,
        headers: {
          'Accept': 'text/vnd.turbo-stream.html',
          'X-CSRF-Token': token || ''
        },
        body: params,
        credentials: 'same-origin'
      })

      if (!response.ok) {
        console.error('POS action failed:', response.status, response.statusText)
        return
      }

      const stream = await response.text()
      if (stream && window.Turbo) {
        window.Turbo.renderStreamMessage(stream)
      }
    } catch (error) {
      console.error('POS action failed', error)
    }
  }
}
