import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['searchInput', 'couponInput', 'searchResults', 'payModal', 'payTotal', 'paymentAmount', 'receivedAmount', 'changeAmount', 'balanceAmount', 'walkInBalanceDiscount', 'walkInDiscountAmount', 'newCustomerModal', 'newCustomerForm', 'newCustomerErrors']

  connect() {
    this.selectedLineIndex = -1
    this.handleKeyboard = this.handleKeyboard.bind(this)
    this.handleCustomerChange = (event) => this.selectCustomer(event)
    document.addEventListener('keydown', this.handleKeyboard)
    $(this.element).on('change', '[data-pos-customer]', this.handleCustomerChange)
    this.focusSearchInput()
    this.hideResults()
  }

  disconnect() {
    document.removeEventListener('keydown', this.handleKeyboard)
    $(this.element).off('change', '[data-pos-customer]', this.handleCustomerChange)
  }

  handleKeyboard(event) {
    const editField = { q: '.cart_input_qty', r: '.cart_input_price', t: '.cart_input_total' }[event.key.toLowerCase()]
    if (
      editField &&
      !event.ctrlKey &&
      !event.metaKey &&
      !event.altKey &&
      (!this.isTypingField(event.target) ||
        (event.target === this.searchInputTarget && this.searchInputTarget.value.length === 0))
    ) {
      event.preventDefault()
      this.focusSelectedLineField(editField)
    } else if (event.key === 'F1') {
      event.preventDefault()
      this.focusSearchInput()
    } else if (event.key === 'F2') {
      event.preventDefault()
      this.element.querySelector('[data-pos-customer]')?.focus()
    } else if (event.key === 'F3') {
      event.preventDefault()
      this.couponInputTarget?.focus()
    } else if (event.key === 'F10') {
      event.preventDefault()
      this.pay()
    } else if (event.key === 'F11') {
      event.preventDefault()
      this.exactPayment()
    } else if (event.key === 'F12') {
      event.preventDefault()
      this.submitCheckout()
    }
     else if (event.key === 'Escape' && this.hasPayModalTarget && !this.payModalTarget.hidden) {
      event.preventDefault()
      this.closePay()
    } else if (
      ['ArrowUp', 'ArrowDown', '+', '-', 'Delete'].includes(event.key) &&
      (!this.isTypingField(event.target) ||
        (event.target === this.searchInputTarget && ['ArrowUp', 'ArrowDown'].includes(event.key)))
    ) {
      event.preventDefault()
      this.handleLineShortcut(event.key)
    }
  }

  isTypingField(target) {
    return ['INPUT', 'TEXTAREA', 'SELECT'].includes(target.tagName)
  }

  handleLineShortcut(key) {
    const lines = [...this.element.querySelectorAll('[data-pos-line]')]
    if (!lines.length) return
    if (key === 'ArrowUp') this.selectedLineIndex = Math.max(0, this.selectedLineIndex - 1)
    if (key === 'ArrowDown') this.selectedLineIndex = Math.min(lines.length - 1, this.selectedLineIndex + 1)
    const line = lines[this.selectedLineIndex < 0 ? 0 : this.selectedLineIndex]
    if (!line) return
    lines.forEach((node) => node.classList.remove('table-primary'))
    line.classList.add('table-primary')
    const itemId = line.dataset.itemId
    if (key === '+') this.incrementLine({ currentTarget: { dataset: { itemId } } })
    if (key === '-') this.decrementLine({ currentTarget: { dataset: { itemId } } })
    if (key === 'Delete') this.removeFromCart({ currentTarget: { dataset: { itemId } } })
  }

  focusSelectedLineField(selector) {
    const lines = [...this.element.querySelectorAll('[data-pos-line]')]
    if (!lines.length) return

    if (this.selectedLineIndex < 0 || this.selectedLineIndex >= lines.length) this.selectedLineIndex = 0
    lines.forEach((node) => node.classList.remove('table-primary'))
    const line = lines[this.selectedLineIndex]
    line.classList.add('table-primary')
    const input = line.querySelector(selector)
    input?.focus()
    input?.select()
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

    const search = this.parseQuantityPrefix(rawValue)
    const params = search.amount
      ? { code: search.query, amount: search.amount }
      : { code: search.query, quantity: search.quantity }

    this.submitAction('/pos/add_item', params)
    this.searchInputTarget.value = ''
    this.hideResults()
    this.focusSearchInput()
  }

  async search(event) {
    const key = event.key
    if (['Enter', 'ArrowUp', 'ArrowDown', 'Escape'].includes(key)) {
      return
    }

    const { quantity, amount, query } = this.parseQuantityPrefix(this.searchInputTarget.value.trim())
    if (query.length < 3) {
      this.hideResults()
      return
    }

    await this.fetchSuggestions(query, quantity, amount)
  }

  parseQuantityPrefix(value) {
    const prefixMatch = value.match(/^(\d+(?:\.\d+)?)([*/])/)
    if (!prefixMatch) return { quantity: '1', amount: null, query: value }

    const query = value.slice(prefixMatch[0].length)
    return prefixMatch[2] === '/'
      ? { quantity: '1', amount: prefixMatch[1], query }
      : { quantity: prefixMatch[1], amount: null, query }
  }

  async fetchSuggestions(query, quantity, amount) {
    try {
      const searchParams = new URLSearchParams({ query, quantity })
      if (amount) searchParams.set('amount', amount)
      const response = await fetch(`/pos/search?${searchParams}`, {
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
                data-item-id="${item.id}" data-item-quantity="${this.escapeHtml(item.quantity)}"
                data-item-amount="${amount ? this.escapeHtml(amount) : ''}">
          <span>
            <span class="fw-semibold d-block">${this.escapeHtml(item.name)}</span>
            <small class="text-muted">${this.escapeHtml(item.sku || 'No SKU')}</small>
          </span>
          <span class="badge text-bg-light">${amount ? `Add ${this.escapeHtml(item.quantity)} ${this.escapeHtml(item.unit_of_measure || '')}` : 'Add'}</span>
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

  async browseCategory(event) {
    event.preventDefault()

    const frame = this.element.querySelector('#pos-category-items')
    if (!frame) return

    frame.setAttribute('aria-busy', 'true')
    try {
      const response = await fetch(event.currentTarget.href, {
        headers: {
          Accept: 'text/html',
          'Turbo-Frame': 'pos-category-items',
          'X-Requested-With': 'XMLHttpRequest'
        },
        credentials: 'same-origin'
      })
      if (!response.ok) throw new Error(`Category request failed (${response.status})`)

      const responseDocument = new DOMParser().parseFromString(await response.text(), 'text/html')
      const responseFrame = responseDocument.querySelector('turbo-frame#pos-category-items')
      if (!responseFrame) throw new Error('Category response did not contain the POS category frame')

      frame.innerHTML = responseFrame.innerHTML
    } catch (error) {
      console.error('POS category browse failed', error)
      frame.innerHTML = '<div class="alert alert-danger mb-0">Could not load items for this category.</div>'
    } finally {
      frame.removeAttribute('aria-busy')
    }
  }

  selectSearchedItem(event) {
    const itemId = event.currentTarget.dataset.itemId
    const quantity = event.currentTarget.dataset.itemQuantity || 1
    const amount = event.currentTarget.dataset.itemAmount
    const params = amount ? { item_id: itemId, amount } : { item_id: itemId, quantity }
    this.submitAction('/pos/add_item', params)
    this.searchInputTarget.value = ''
    this.hideResults()
    this.focusSearchInput()
  }

  addQuickProduct(event) {
    const itemId = event.currentTarget.dataset.itemId
    this.submitAction('/pos/add_item', { item_id: itemId, quantity: 1 })
    this.focusSearchInput()
  }

  addCategoryItem(event) {
    const { itemId, categoryId } = event.currentTarget.dataset
    this.submitAction('/pos/add_item', {
      item_id: itemId,
      quantity: 1,
      category_id: categoryId
    })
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

  setLinePrice(event) {
    this.submitAction('/pos/set_line_price', {
      item_id: event.currentTarget.dataset.itemId,
      price: event.currentTarget.value
    })
    this.focusSearchInput()
  }

  setLineTotal(event) {
    this.submitAction('/pos/set_line_total', {
      item_id: event.currentTarget.dataset.itemId,
      total: event.currentTarget.value
    })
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

  openNewCustomer() {
    this.newCustomerModalTarget.hidden = false
    this.newCustomerErrorsTarget.hidden = true
    this.newCustomerFormTarget.querySelector('[name="name"]').focus()
  }

  closeNewCustomer() {
    this.newCustomerModalTarget.hidden = true
  }

  async createCustomer(event) {
    event.preventDefault()
    const form = this.newCustomerFormTarget
    const submitButton = form.querySelector('[type="submit"]')
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    const params = new URLSearchParams(new FormData(form))
    if (token) params.append('authenticity_token', token)
    submitButton.disabled = true
    this.newCustomerErrorsTarget.hidden = true

    try {
      const response = await fetch('/pos/create_customer', {
        method: 'POST',
        headers: {
          Accept: 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8',
          'X-CSRF-Token': token || ''
        },
        body: params,
        credentials: 'same-origin'
      })
      const result = await response.json()

      if (!response.ok) {
        this.newCustomerErrorsTarget.textContent = (result.errors || ['Could not save customer.']).join(', ')
        this.newCustomerErrorsTarget.hidden = false
        return
      }

      const selector = this.element.querySelector('[data-pos-customer]')
      const option = new Option(result.name, result.id, true, true)
      selector.add(option)
      selector.value = String(result.id)
      window.$?.(selector).trigger('change.select2')
      this.closeNewCustomer()
      form.reset()
    } catch (error) {
      console.error('POS customer creation failed', error)
      this.newCustomerErrorsTarget.textContent = 'Could not save customer. Please try again.'
      this.newCustomerErrorsTarget.hidden = false
    } finally {
      submitButton.disabled = false
    }
  }

  applyCoupon() {
    this.submitAction('/pos/apply_coupon', { code: this.couponInputTarget.value })
  }

  removeCoupon() {
    this.submitAction('/pos/remove_coupon', {}, 'delete')
  }

  pay() {
    if (!this.hasPayModalTarget) return
    this.payModalTarget.hidden = false
    this.updatePaymentSummary()
    const cash = this.paymentAmountTargets.find((input) => input.dataset.posPaymentMethod === 'cash')
    cash?.focus()
    cash?.select()
  }

  closePay() {
    if (this.hasPayModalTarget) this.payModalTarget.hidden = true
    this.focusSearchInput()
  }

  updatePaymentSummary() {
    const total = Number(this.payTotalTarget?.textContent || 0)
    const received = this.paymentAmountTargets.reduce((sum, input) => sum + Math.max(Number(input.value) || 0, 0), 0)
    const change = Math.max(received - total, 0)
    const balance = Math.max(total - received, 0)
    const discount = this.hasWalkInBalanceDiscountTarget && this.walkInBalanceDiscountTarget.checked ? balance : 0
    this.receivedAmountTarget.textContent = received.toFixed(2)
    this.changeAmountTarget.textContent = change.toFixed(2)
    this.balanceAmountTarget.textContent = (balance - discount).toFixed(2)
    if (this.hasWalkInDiscountAmountTarget) this.walkInDiscountAmountTarget.textContent = discount.toFixed(2)
  }

  exactPayment() {
    this.paymentAmountTargets.forEach((input) => { input.value = input.dataset.posPaymentMethod === 'cash' ? this.payTotalTarget.textContent : '0' })
    this.updatePaymentSummary()
  }

  setQuickCash(event) {
    this.paymentAmountTargets.forEach((input) => { input.value = input.dataset.posPaymentMethod === 'cash' ? event.currentTarget.dataset.amount : '0' })
    this.updatePaymentSummary()
  }

  async submitCheckout() {
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    const params = new URLSearchParams()
    this.paymentAmountTargets.forEach((input) => {
      const amount = Number(input.value) || 0
      if (amount <= 0) return
      const method = input.dataset.posPaymentMethod
      params.append('payments[][payment_method]', method)
      params.append('payments[][amount]', amount)
    })
    if (this.hasWalkInBalanceDiscountTarget && this.walkInBalanceDiscountTarget.checked) {
      params.append('discount_walk_in_balance', '1')
    }
    if (token) params.append('authenticity_token', token)

    const button = this.element.querySelector('[data-action="click->pos#submitCheckout"]')
    if (button) button.disabled = true
    try {
      const response = await fetch('/pos/checkout', {
        method: 'POST',
        headers: { Accept: 'text/vnd.turbo-stream.html', 'X-CSRF-Token': token || '' },
        body: params,
        credentials: 'same-origin'
      })
      const stream = await response.text()
      if (stream && window.Turbo) window.Turbo.renderStreamMessage(stream)
      if (!response.ok && button) {
        button.disabled = false
        this.pay()
      }
    } catch (error) {
      console.error('Checkout failed', error)
      if (button) button.disabled = false
    }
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
