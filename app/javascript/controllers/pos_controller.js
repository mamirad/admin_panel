import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['searchInput', 'couponInput', 'searchResults']

  connect() {
    this.focusSearchInput()
    this.hideResults()
  }

  focusSearchInput() {
    if (!this.hasSearchInputTarget) return

    requestAnimationFrame(() => {
      this.searchInputTarget.focus()
      const valueLength = this.searchInputTarget.value.length
      this.searchInputTarget.setSelectionRange(valueLength, valueLength)
    })
  }

  scanOrSearch(event) {
    if (event.key !== 'Enter') return
    event.preventDefault()

    const rawValue = this.searchInputTarget.value.trim()
    if (!rawValue) return

    if (this.hasSearchResultsTarget && !this.searchResultsTarget.hidden && this.searchResultsTarget.children.length > 0) {
      const firstItem = this.searchResultsTarget.querySelector('[data-item-id]')
      if (firstItem) {
        this.selectSearchedItem({ currentTarget: firstItem })
        return
      }
    }

    const prefixMatch = rawValue.match(/^(\d+)\*/)
    const quantity = prefixMatch ? Number(prefixMatch[1]) : 1
    const code = prefixMatch ? rawValue.replace(prefixMatch[0], '') : rawValue

    this.submitAction('/pos/add_item', { code, quantity })
    this.searchInputTarget.value = ''
    this.hideResults()
    this.focusSearchInput()
  }

  async search(event) {
    const key = event.key
    if (['Enter', 'ArrowUp', 'ArrowDown', 'Escape'].includes(key)) {
      return
    }

    const query = this.searchInputTarget.value.trim()
    if (query.length < 3) {
      this.hideResults()
      return
    }

    await this.fetchSuggestions(query)
  }

  async fetchSuggestions(query) {
    try {
    const prefixMatch = query.match(/^(\d+)\*/)
    const quantity = prefixMatch ? Number(prefixMatch[1]) : 1
    const searched_query = prefixMatch ? query.replace(prefixMatch[0], '') : query
      const response = await fetch(`/pos/search?query=${encodeURIComponent(searched_query)}&quantity=${quantity}`, {
        method: 'GET',
        headers: {
          Accept: 'application/json',
          'X-Requested-With': 'XMLHttpRequest'
        },
        credentials: 'same-origin'
      })

      if (!response.ok) {
        this.hideResults()
        return
      }

      const data = await response.json()
      const items = data.items || []

      if (!items.length) {
        this.hideResults()
        return
      }

      this.searchResultsTarget.innerHTML = items.map((item) => `
        <button type="button" class="list-group-item list-group-item-action d-flex justify-content-between align-items-center"
                data-action="click->pos#selectSearchedItem"
                data-item-id="${item.id}" data-item-quantity="${item.quantity}">
          <span>
            <span class="fw-semibold d-block">${this.escapeHtml(item.name)}</span>
            <small class="text-muted">${this.escapeHtml(item.sku || 'No SKU')}</small>
          </span>
          <span class="badge text-bg-light">Add</span>
        </button>
      `).join('')

      this.searchResultsTarget.hidden = false
      this.searchResultsTarget.classList.remove('d-none')
    } catch (error) {
      console.error('POS search failed', error)
      this.hideResults()
    }
  }

  escapeHtml(value) {
    return String(value)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#039;')
  }

  hideResults() {
    if (!this.hasSearchResultsTarget) return
    this.searchResultsTarget.innerHTML = ''
    this.searchResultsTarget.hidden = true
    this.searchResultsTarget.classList.add('d-none')
  }

  selectSearchedItem(event) {
    const itemId = event.currentTarget.dataset.itemId
    const quantity = event.currentTarget.dataset.itemQuantity || 1
    this.submitAction('/pos/add_item', { item_id: itemId, quantity: quantity })
    this.searchInputTarget.value = ''
    this.hideResults()
    this.focusSearchInput()
  }

  addQuickProduct(event) {
    const itemId = event.currentTarget.dataset.itemId
    this.submitAction('/pos/add_item', { item_id: itemId, quantity: 1 })
    this.focusSearchInput()
  }

  incrementLine(event) {
    this.submitAction('/pos/increment', { item_id: event.currentTarget.dataset.itemId })
    this.focusSearchInput()
  }

  decrementLine(event) {
    this.submitAction('/pos/decrement', { item_id: event.currentTarget.dataset.itemId })
    this.focusSearchInput()
  }

  changeQty(event) {
    this.submitAction('/pos/set_qty', { item_id: event.currentTarget.dataset.itemId, quantity: event.currentTarget.value })
    this.focusSearchInput()
  }

  removeFromCart(event) {
    this.submitAction('/pos/remove_item', { item_id: event.currentTarget.dataset.itemId })
    this.focusSearchInput()
  }

  undoLastRemove() {
    this.submitAction('/pos/undo_remove')
  }

  clearCart() {
    this.submitAction('/pos/clear', {}, 'delete')
    this.focusSearchInput()
  }

  selectCustomer(event) {
    const customerId = event.currentTarget.value
    this.submitAction('/pos/set_customer', { customer_id: customerId })
  }

  applyCoupon() {
    this.submitAction('/pos/apply_coupon', { code: this.couponInputTarget.value })
  }

  removeCoupon() {
    this.submitAction('/pos/remove_coupon', {}, 'delete')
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
