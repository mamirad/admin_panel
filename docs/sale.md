# POS Sale Module: Implementation Spec

> **Instructions for the AI coding assistant:** Implement this module completely in the existing Rails app. Before writing code, **inspect the existing project** (Rails version, `Gemfile`, JS setup, `db/schema.rb`, `Product`, `Inventory`, `Customer` models, layout, auth, any settings mechanism) and adapt every column/model name below to what actually exists. Where this spec says `# ADAPT`, check the real name.
>
> **Work in phases and commit after each one:**
> 1. **Phase 0: install Hotwire** (section 4). Do not start the sale module until the Phase 0 checklist passes.
> 2. Then follow the build order in section 20.
>
> The POS screen is used **all day, every day**, so speed and simplicity come first: it must update without full page reloads (Turbo Frames/Streams + Stimulus), and every interaction should take the fewest possible taps/keystrokes.

---

## 1. Goal

Build a **very easy, very fast, single-screen sale (POS) module** for a Rails app.

**Guiding principle:** scan or search, adjust quantity, (optional discount/coupon), press Pay, enter money received, confirm. Done.

## 2. Existing context

- Rails app with an **inventory module** already built.
- `inventories` table has a `remaining_quantity` column. **On sale completion, `remaining_quantity` must be decreased** by the quantity sold.
- `customers` table exists.
- **`plutus` gem** is installed. Completed sales must post double-entry accounting entries.
- **Hotwire is NOT installed yet.** It must be installed first (Phase 0), because the whole point of the sale screen is to update without refreshing the page.
- Currency: PKR. Payment methods used locally: Cash, JazzCash (also Easypaisa, Card).

## 3. Core requirements

1. The **cart (draft sale) lives in cache/session, not in the DB.** Nothing is written to the database until the cashier clicks **Pay** and confirms.
2. On confirmation, everything is saved in **one DB transaction**: sale, sale items, discounts, payments, stock deduction, coupon redemption, Plutus entries.
3. **Customer is optional.** The cashier can pick an existing customer or **quick-add a new one** (name + phone) without leaving the sale screen.
4. **Multiple payment methods on one sale** (e.g. part Cash, part JazzCash).
5. **Change calculation:** on clicking Pay, show a modal with the total and an input for the amount received. Live-display how much to **give back** to the customer.
   - Example: total 150, customer gives 200 → enter 200 → screen shows **Change: 50**.
   - Example: total 200, customer gives 200 → Change: 0.
6. **Sale statuses:**
   - `paid` (completed): full amount paid.
   - `partially_paid`: some amount paid, balance remains. **Requires a customer.**
   - `unpaid`: nothing paid. **Requires a customer.**
   - `cancelled`: voided/cancelled after completion (section 13).
7. **Partially paid / unpaid sales must be linked to a customer**; fully paid sales may be walk-in (no customer).
8. **Stock is validated** at completion. If a product has insufficient `remaining_quantity`, block the sale with a clear message naming the product and remaining quantity.
9. **Discounts (three kinds + promotions):**
   - **Per-product (line) discount**, entered by the cashier, as amount or percent.
   - **Whole-sale (order) discount**, entered by the cashier, as amount or percent.
   - **Automatic promotions** (rules configured by the admin, applied automatically).
   - **Coupons** (code entered by the cashier).
10. **Sales tax** calculated per product on the discounted amount, supporting tax-exclusive or tax-inclusive prices.
11. **Quantity can be increased/decreased very easily** (section 12).
12. **Accounting:** completed sales post Plutus entries (revenue, discounts, tax payable, receivable for unpaid balance, COGS/inventory).
13. **No full page reloads** anywhere in the sale flow: every action (add item, change quantity, apply discount, pick customer, pay) updates the page via Turbo Frames/Streams and Stimulus.

## 4. Phase 0: Install Hotwire (do this first)

The app currently has no Hotwire. Install and verify it **before** building the sale module. Make this its own commit(s).

### 4.1 Detect the current setup

Check and report: Rails version, how JavaScript is built (`importmap-rails`, `jsbundling-rails` with esbuild/webpack/rollup, Webpacker, or Sprockets-only), whether `turbolinks`, `rails-ujs`, `jquery`, or `jquery_ujs` are present, and which third-party JS widgets are used (datepickers, select2, charts, etc.).

- **Rails 7.0+** is preferred. **Rails 6.1** works but is less convenient. If Rails is older than 6.1, stop and tell the user (an upgrade is needed).
- Choose the **least disruptive** JS path and explain the choice to the user:
  - Sprockets/Propshaft with no JS bundler → `importmap-rails` (`bin/rails importmap:install`).
  - Already using `jsbundling-rails` (esbuild etc.) → keep it; install the npm packages.
  - Webpacker (Rails 6) → prefer migrating to `jsbundling-rails` or importmap; if not possible, install `@hotwired/turbo-rails` and `@hotwired/stimulus` via yarn and import them in the pack.

### 4.2 Install

```bash
bundle add turbo-rails stimulus-rails
bin/rails turbo:install stimulus:install
```

Ensure the layout has `csrf_meta_tags`, `csp_meta_tag`, and the JS include tag for the chosen setup (`javascript_importmap_tags` or `javascript_include_tag "application", type: "module"`).

### 4.3 Migrate safely (incrementally)

Turbo Drive changes how links and forms behave. To avoid breaking existing pages:

1. **Start with Turbo Drive disabled globally** (`Turbo.session.drive = false` in `app/javascript/application.js`) so existing pages behave exactly as before.
2. Remove `turbolinks` and `rails-ujs`/`jquery_ujs`. Convert legacy UJS attributes:
   - `remote: true` → normal `form_with` (Turbo handles it) or `data: { turbo_frame: ... }`
   - `link_to ..., method: :delete` → `button_to ..., method: :delete` or `data: { turbo_method: :delete }`
   - `data-confirm` → `data: { turbo_confirm: "..." }`
3. **Controller rules for Turbo** (the most common breakage):
   - After a successful non-GET request (create/update/destroy): `redirect_to ..., status: :see_other`.
   - When validation fails: `render :new` / `render :edit`, **`status: :unprocessable_entity`**.
4. Move page-init JS (`$(document).ready`, `turbolinks:load`) into **Stimulus controllers** or `turbo:load` listeners. Third-party widgets must initialize on connect and clean up on disconnect / `turbo:before-cache`.
5. Enable Turbo Drive per section with `data-turbo="true"` (or globally once everything is verified), and use `data-turbo="false"` as the escape hatch for any legacy page that misbehaves.
6. Use **Turbo Frames** for in-page pieces (modals, inline forms, search-as-you-type lists) and **Turbo Streams** for updating flash messages and lists after form submissions. The sale screen (section 15) is built almost entirely from Turbo Frames/Streams plus Stimulus for the live calculations (change amount, totals).

### 4.4 Phase 0 checklist (must pass before continuing)

- App boots; `bin/rails test` (or the existing suite) still passes.
- Every existing page still loads; every existing form still saves and shows validation errors.
- Delete/confirm buttons still work; date pickers/selects/charts still initialize after navigation.
- Turbo Drive is enabled at least for the new sales/admin sections; navigation there does not do a full page reload.
- Stimulus loads a sample controller.

## 5. Pricing rules (single source of truth)

All price math lives in **one service: `Pricing::Calculate`** (section 9). It is used by the cart screen (live totals), the Pay modal, and `Sales::Complete`. The client never sends prices or totals; the server always recomputes.

**Calculation order (do not change):**

1. **Line gross** = `unit_price × quantity`.
2. **Promotions** (automatic): for each line, the single best applicable line-scope promotion (largest discount) applies. Then order-scope promotions apply (see rules below).
3. **Manual line discount** (cashier): applied to the line amount remaining after its promotion. Percent (0-100) or fixed amount. Never below 0.
4. **Coupon** (one per sale): applied to the running order amount after steps 2-3. Capped by the coupon's max discount and by the remaining amount.
5. **Manual order discount** (cashier): applied to the amount remaining after the coupon. Percent or fixed amount. Never below 0.
6. **Order-level discounts (order promotions, coupon, manual order discount) are allocated across lines proportionally** to each line's remaining amount, so tax and reporting are per line. Use **largest-remainder rounding** so allocated pieces sum exactly to the order-level discount.
7. **Tax** per line on the final discounted line amount `N = gross - all discounts`:
   - **Tax-exclusive** (`prices_include_tax = false`): `tax = round(N × rate / 100)`, `line_total = N + tax`.
   - **Tax-inclusive** (`prices_include_tax = true`): `tax = round(N × rate / (100 + rate))`, `line_total = N`.
8. **Sale totals:** `subtotal = Σ gross`, `discount = Σ all discounts`, `tax = Σ line tax`, `total = Σ line_total`.

**Rounding:** `BigDecimal`, 2 decimals, round half up. Never use floats.

**Rules:**
- **Promotions:** per line, only the best single promotion applies unless a promotion is marked `stackable`. Buy-X-Get-Y free units are still sold units (they reduce stock).
- **Coupon vs promotions:** setting `coupon_stackable_with_promotions` (default `true`). If `false`, a valid coupon is rejected when any promotion applied.
- **Manual discounts limit:** setting `max_cashier_discount_percent` (default e.g. 10). A manual line/order discount above this needs permission. Implement a `can_override_discount?(user)` hook that currently returns `true` for everyone, so roles can be added later.
- **Never allow** a negative total, a discount larger than the amount, or a sale price below zero.
- Optional warning (non-blocking) when a discounted line sells below `unit_cost`.

## 6. Database migrations

```ruby
class CreateSalesModule < ActiveRecord::Migration[7.1]   # ADAPT version
  def change
    create_table :sales do |t|
      t.string     :invoice_no, index: { unique: true }
      t.references :customer, foreign_key: true, null: true       # optional
      t.references :user, null: false, foreign_key: true          # cashier
      t.integer    :status, null: false, default: 0
      t.decimal    :subtotal,     precision: 12, scale: 2, null: false, default: 0  # sum of line gross
      t.decimal    :discount,     precision: 12, scale: 2, null: false, default: 0  # total of ALL discounts
      t.decimal    :tax,          precision: 12, scale: 2, null: false, default: 0
      t.decimal    :total,        precision: 12, scale: 2, null: false, default: 0
      t.decimal    :paid_amount,  precision: 12, scale: 2, null: false, default: 0  # applied to the sale (excludes change)
      t.decimal    :change_given, precision: 12, scale: 2, null: false, default: 0
      t.boolean    :prices_include_tax, null: false, default: false                 # snapshot of the setting
      t.string     :coupon_code
      t.text       :note
      t.text       :cancel_reason
      t.references :cancelled_by, foreign_key: { to_table: :users }, null: true
      t.datetime   :cancelled_at
      t.timestamps
    end
    add_index :sales, :status
    add_index :sales, :created_at

    create_table :sale_items do |t|
      t.references :sale,    null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.integer    :quantity, null: false                                   # ADAPT: decimal if sold by weight
      t.decimal    :unit_price,  precision: 12, scale: 2, null: false       # SNAPSHOT of price at time of sale
      t.decimal    :unit_cost,   precision: 12, scale: 2, null: false, default: 0  # SNAPSHOT for COGS
      t.decimal    :gross_total, precision: 12, scale: 2, null: false       # unit_price * quantity
      t.decimal    :discount,    precision: 12, scale: 2, null: false, default: 0  # all discounts allocated to this line
      t.decimal    :tax_rate,    precision: 5,  scale: 2, null: false, default: 0  # SNAPSHOT percent
      t.decimal    :tax_amount,  precision: 12, scale: 2, null: false, default: 0
      t.decimal    :line_total,  precision: 12, scale: 2, null: false       # what the customer pays for this line
      t.timestamps
    end

    # Audit trail: every discount applied to a sale
    create_table :sale_discounts do |t|
      t.references :sale, null: false, foreign_key: true
      t.references :sale_item, foreign_key: true, null: true   # null for order-level discounts
      t.string     :kind, null: false      # line_manual | promotion | coupon | order_manual
      t.string     :source_type            # "Promotion" / "Coupon" (polymorphic-ish, optional)
      t.bigint     :source_id
      t.string     :label                  # e.g. "Buy 2 Get 1", "EID10", "Manual 5%"
      t.string     :value_type             # percent | amount (for manual)
      t.decimal    :value, precision: 12, scale: 2                       # entered value
      t.decimal    :amount, precision: 12, scale: 2, null: false         # actual money discounted
      t.timestamps
    end

    create_table :payments do |t|
      t.references :sale, null: false, foreign_key: true
      t.string     :payment_method, null: false      # cash, jazzcash, easypaisa, card
      t.decimal    :amount, precision: 12, scale: 2, null: false   # NET amount applied to sale (cash received minus change)
      t.string     :reference                        # e.g. JazzCash transaction id
      t.references :user, foreign_key: true
      t.timestamps
    end

    create_table :promotions do |t|
      t.string   :name, null: false
      t.string   :promo_type, null: false    # percent_off | amount_off | buy_x_get_y
      t.string   :scope, null: false         # product | category | order
      t.references :product,  foreign_key: true, null: true
      t.bigint   :category_id                # ADAPT: only if products have categories (add FK)
      t.decimal  :value, precision: 12, scale: 2            # percent or amount per unit / per order
      t.integer  :buy_qty                                   # for buy_x_get_y
      t.integer  :get_qty                                   # for buy_x_get_y (free units)
      t.decimal  :min_order_amount, precision: 12, scale: 2 # for order scope
      t.datetime :starts_at
      t.datetime :ends_at
      t.integer  :priority, null: false, default: 0
      t.boolean  :stackable, null: false, default: false
      t.boolean  :active, null: false, default: true
      t.timestamps
    end

    create_table :coupons do |t|
      t.string   :code, null: false, index: { unique: true }   # store upcased
      t.string   :discount_type, null: false                   # percent | amount
      t.decimal  :value, precision: 12, scale: 2, null: false
      t.decimal  :min_order_amount,    precision: 12, scale: 2
      t.decimal  :max_discount_amount, precision: 12, scale: 2 # cap for percent coupons
      t.datetime :starts_at
      t.datetime :expires_at
      t.integer  :usage_limit                                  # total redemptions, nil = unlimited
      t.integer  :per_customer_limit                           # nil = unlimited (needs a customer)
      t.integer  :used_count, null: false, default: 0
      t.references :customer, foreign_key: true, null: true    # restrict to one customer (optional)
      t.boolean  :active, null: false, default: true
      t.timestamps
    end

    create_table :coupon_redemptions do |t|
      t.references :coupon, null: false, foreign_key: true
      t.references :sale,   null: false, foreign_key: true
      t.references :customer, foreign_key: true, null: true
      t.decimal    :amount, precision: 12, scale: 2, null: false
      t.timestamps
    end

    add_column :products, :tax_rate, :decimal, precision: 5, scale: 2, default: 0, null: false  # ADAPT: skip if it exists
  end
end
```

> **Important:** the payments column is `payment_method`, not `method` (`method` clashes with `Object#method`).
>
> Prefer also creating a `stock_movements` table (product_id, sale_id, quantity_change, reason, created_at) as an audit trail. Recommended, not mandatory.
>
> `products.tax_rate` is a percent (e.g. `17.0`). A value of `0` means the product is tax-free; there is no fallback at calculation time. Instead, pre-fill new products with the `default_tax_rate` setting in the product form.

## 7. Settings

Use the app's existing settings mechanism, or create a single-row `pos_settings` table / `PosSetting` model. Keys:

| Key | Default | Meaning |
|---|---|---|
| `prices_include_tax` | `false` | Whether product selling prices already include tax |
| `default_tax_rate` | `0` | Default tax % for new products |
| `max_cashier_discount_percent` | `10` | Above this, `can_override_discount?` is required |
| `coupon_stackable_with_promotions` | `true` | Allow a coupon on top of automatic promotions |
| `allow_negative_stock` | `false` | If true, only warn on insufficient stock instead of blocking |
| `shop_name`, `shop_address`, `shop_phone`, `tax_registration_no` | | Shown on the receipt |

## 8. Models

```ruby
class Sale < ApplicationRecord
  belongs_to :customer, optional: true
  belongs_to :user
  belongs_to :cancelled_by, class_name: "User", optional: true
  has_many :sale_items,  dependent: :restrict_with_error
  has_many :sale_discounts, dependent: :restrict_with_error
  has_many :payments,    dependent: :restrict_with_error
  has_one  :coupon_redemption, dependent: :restrict_with_error

  enum :status, { unpaid: 0, partially_paid: 1, paid: 2, cancelled: 3 }

  validates :customer, presence: true, if: -> { unpaid? || partially_paid? }

  def balance_due = total - paid_amount
end

class SaleItem < ApplicationRecord
  belongs_to :sale
  belongs_to :product
  has_many :sale_discounts
end

class SaleDiscount < ApplicationRecord
  KINDS = %w[line_manual promotion coupon order_manual].freeze
  belongs_to :sale
  belongs_to :sale_item, optional: true
  validates :kind, inclusion: { in: KINDS }
end

class Payment < ApplicationRecord
  METHODS = { "cash" => "Cash", "jazzcash" => "JazzCash",
              "easypaisa" => "Easypaisa", "card" => "Card" }.freeze
  belongs_to :sale
  validates :payment_method, inclusion: { in: METHODS.keys }
  validates :amount, numericality: { greater_than: 0 }
end

class Promotion < ApplicationRecord
  PROMO_TYPES = %w[percent_off amount_off buy_x_get_y].freeze
  SCOPES      = %w[product category order].freeze
  belongs_to :product, optional: true
  validates :name, presence: true
  validates :promo_type, inclusion: { in: PROMO_TYPES }
  validates :scope, inclusion: { in: SCOPES }
  validates :buy_qty, :get_qty, numericality: { greater_than: 0 }, if: -> { promo_type == "buy_x_get_y" }
  validate  :order_scope_rules   # order scope: only percent_off/amount_off, needs min_order_amount

  scope :running, ->(t = Time.current) {
    where(active: true)
      .where("starts_at IS NULL OR starts_at <= ?", t)
      .where("ends_at IS NULL OR ends_at >= ?", t)
  }
end

class Coupon < ApplicationRecord
  belongs_to :customer, optional: true
  has_many :coupon_redemptions
  before_validation { self.code = code.to_s.strip.upcase }
  validates :code, presence: true, uniqueness: true
  validates :discount_type, inclusion: { in: %w[percent amount] }
  validates :value, numericality: { greater_than: 0 }

  # Returns [true, nil] or [false, "reason"] given the current order amount and customer
  def check(order_amount:, customer:, at: Time.current)
    return [false, "Coupon is inactive"]                       unless active
    return [false, "Coupon not started yet"]                   if starts_at && starts_at > at
    return [false, "Coupon expired"]                           if expires_at && expires_at < at
    return [false, "Coupon usage limit reached"]               if usage_limit && used_count >= usage_limit
    return [false, "Minimum order is #{min_order_amount}"]     if min_order_amount && order_amount < min_order_amount
    return [false, "Coupon is for a specific customer"]        if self.customer_id && self.customer_id != customer&.id
    if per_customer_limit
      return [false, "Select a customer to use this coupon"]   if customer.nil?
      return [false, "Customer already used this coupon"]      if coupon_redemptions.where(customer: customer).count >= per_customer_limit
    end
    [true, nil]
  end
end
```

Also generate helpers: `Coupon.generate_code` (random, 8 chars, uppercase, no ambiguous characters).

## 9. Cart (cache-backed, per cashier) and the pricing service

Create `app/models/pos_cart.rb` (plain Ruby class, not ActiveRecord).

- Storage key: `"pos_cart:#{user.id}"` in `Rails.cache`, expiring after 12 hours.
- **`Rails.cache` must be a real store** (Redis / Solid Cache / file store; memory store in dev). Verify `config/environments/*.rb`; it must not be `:null_store`. If no real cache is available, use `session` (store only IDs and inputs, per below).
- Stored data (IDs and inputs only; **never prices**, they are re-read from `Product` on every render):

```ruby
{
  items: { "product_id" => { qty: 2, discount_type: nil, discount_value: nil } },
  customer_id: nil,
  order_discount: { type: nil, value: nil },   # type: "percent" | "amount"
  coupon_code: nil,
  last_removed: nil                             # for Undo
}
```

- Methods:
  - `add(product_id, qty = 1)`: if already in cart, **increase quantity** (no duplicate lines).
  - `increment(product_id, by = 1)` / `decrement(product_id, by = 1)`: decrement at qty 1 **removes the line** and stores it in `last_removed`.
  - `set_qty(product_id, qty)`: qty <= 0 removes the line (also stored for Undo).
  - `remove(product_id)`, `undo_remove`
  - `set_line_discount(product_id, type, value)` / `clear_line_discount(product_id)`
  - `set_order_discount(type, value)` / `clear_order_discount`
  - `apply_coupon(code)` (stores the code; validity is checked by the calculator) / `remove_coupon`
  - `set_customer(customer_id)` / `customer`
  - `pricing` → memoized `Pricing::Calculate.new(self, settings).call` result
  - `empty?`, `clear`
- Warn (do not crash) in the UI if cart quantity exceeds `remaining_quantity`. Hard-block happens at completion (unless `allow_negative_stock`).

### `Pricing::Calculate`

File: `app/services/pricing/calculate.rb`. **Pure calculation, no DB writes.** Implements section 5 exactly.

**Input:** cart data (items, order_discount, coupon_code, customer), settings.
**Output:** a `Pricing::Result` (Struct/PORO):

```ruby
Result:
  lines:      [Line]
  subtotal, discount, tax, total            # BigDecimal
  order_discounts: [{ kind:, label:, source:, value_type:, value:, amount: }]   # promo(order), coupon, order_manual
  coupon:     Coupon or nil
  coupon_error: String or nil               # shown under the coupon field, coupon ignored if invalid
  warnings:   [String]                      # below-cost, stock, cap reached, etc.

Line:
  product, quantity, unit_price, gross_total
  promotion (record or nil), promotion_discount
  manual_discount, manual_type, manual_value
  order_share                                # allocated order-level discounts
  discount (sum of all), tax_rate, tax_amount, line_total
  stock_warning (bool)
```

Behavior details:
- Read `unit_price` from the product and `tax_rate` from the product.
- **Best-promotion selection** per line among running promotions matching product/category. `percent_off` = `gross × value%`. `amount_off` = `value × quantity` (capped at gross). `buy_x_get_y` = `floor(qty / (buy_qty + get_qty)) × get_qty × unit_price`.
- **Order-scope promotions:** applies if the amount after line promotions/manual discounts is ≥ `min_order_amount`.
- **Manual discounts:** validate ranges (percent 0-100, amount ≤ remaining). Invalid → ignored with a warning.
- **Invalid or ineligible coupon:** do not raise; set `coupon_error` and leave it out of totals (the cart screen shows the reason). `Sales::Complete` re-validates and blocks.
- Allocation of order-level discounts across lines by remaining amount with largest-remainder rounding.
- Deterministic and idempotent: same input → same output.

## 10. Service: `Sales::Complete`

File: `app/services/sales/complete.rb`

**Input:** `cart:`, `user:`, `payments:` (array of `{ payment_method:, amount:, reference: }`).
**Output:** `[sale, change]`.

Logic:

```
pricing  = cart.pricing (fresh, re-run from current DB state at commit time)
total    = pricing.total
received = sum of all payment amounts entered (only amounts > 0)
paid     = min(received, total)          # amount applied to the sale
change   = received - paid               # money handed back to customer
cash_in  = sum of cash payment amounts
```

Validations (raise `Sales::Complete::Error` with a friendly message):
- Cart must not be empty.
- If a coupon is in the cart, it must be valid **now** (re-check with a row lock, see step below); otherwise raise "Coupon: <reason>".
- **Change can only be returned from cash:** `change <= cash_in`. (Cannot give change on a JazzCash/card overpayment.)
- If `paid < total` a **customer is required**.
- Manual discounts above `max_cashier_discount_percent` require `can_override_discount?(user)`.

Inside `ActiveRecord::Base.transaction`:
1. Create `Sale` with status: `paid` if `paid >= total`, `unpaid` if `paid == 0`, else `partially_paid`. Set `subtotal`, `discount`, `tax`, `total`, `paid_amount = paid`, `change_given = change`, `prices_include_tax`, `coupon_code`.
2. Set `invoice_no` (e.g. `INV-000123` from the id, or a sequence).
3. For each line: **lock the inventory row** (`Inventory.lock.find_by!(product_id:)`), verify `remaining_quantity >= quantity` (else raise Error naming the product and stock left, unless `allow_negative_stock`), **decrease `remaining_quantity`**, create the `SaleItem` with snapshots (`unit_price`, `unit_cost`, `gross_total`, `discount`, `tax_rate`, `tax_amount`, `line_total`). Optionally create a `StockMovement`.
   - If a product has multiple inventory rows (batches), deduct oldest first across rows. `# ADAPT`
4. Create `SaleDiscount` rows: line-level (`line_manual`, `promotion`) linked to their `sale_item`, order-level (`coupon`, `order_manual`, order promotions) with no `sale_item`. Each stores label, source, entered value, and actual amount.
5. **Coupon:** `Coupon.lock.find(id)`, re-run `check`, create `CouponRedemption`, increment `used_count`.
6. Create `Payment` records with **net amounts**: for cash payments, subtract the change from the cash amount (e.g. total 150, cash 200 → store cash 150). Skip zero-amount payments.
7. Call `Sales::Accounting.post_sale(sale)` (section 11).
8. `cart.clear`.

Everything above succeeds or fails together. Any error rolls back the whole thing and the **cart is kept intact** so the cashier can fix it and retry.

## 11. Plutus accounting

### Accounts (create via seed, idempotent)

```ruby
%w[Cash JazzCash Easypaisa Card].each { |n| Plutus::Asset.find_or_create_by!(name: n) }
Plutus::Asset.find_or_create_by!(name: "Accounts Receivable")
Plutus::Asset.find_or_create_by!(name: "Inventory")           # skip if the inventory module already has one
Plutus::Revenue.find_or_create_by!(name: "Sales Revenue")
Plutus::Revenue.find_or_create_by!(name: "Sales Discounts", contra: true)   # contra-revenue
Plutus::Liability.find_or_create_by!(name: "Sales Tax Payable")
Plutus::Expense.find_or_create_by!(name: "Cost of Goods Sold")
```

### `Sales::Accounting.post_sale(sale)` creates two entries

**Entry 1: Revenue** (`commercial_document: sale`)

```
gross_revenue = sale.total + sale.discount - sale.tax     # works for tax-exclusive AND tax-inclusive

Debits:  one per payment (account by method, net amount)
         Accounts Receivable         = sale.balance_due   (if > 0)
         Sales Discounts             = sale.discount      (if > 0)
Credits: Sales Revenue               = gross_revenue
         Sales Tax Payable           = sale.tax           (if > 0)
```

This balances: debits = `total + discount`, credits = `(total + discount - tax) + tax`. Plutus rejects unbalanced entries, so this must hold exactly.

**Entry 2: COGS** (skip if cost is 0)
- Debit: **Cost of Goods Sold**, Credit: **Inventory**, amount = `sum(unit_cost * quantity)`

### `Sales::Accounting.post_payment(sale, payment)` (used when a customer pays a remaining balance later)
- Debit: payment method account, Credit: **Accounts Receivable**.

### Reversal (for cancellation)
- Post reversing entries (swap debits and credits) of the original entries. Never delete Plutus entries.

## 12. Quantity: increase / decrease must be effortless

This is the most-used interaction, so make it very fast, all via Turbo (no full reload):

- Each cart line has large **`-`** and **`+`** buttons (touch friendly), with the quantity between them.
- **Clicking/tapping the quantity** selects all text so the cashier can type a new number and press Enter (focus returns to the search/barcode input).
- **Scan the same item again = +1** (never a new line).
- **Quantity prefix in the search box:** typing `5*` then scanning/selecting a product adds 5 units (e.g. `5*8901234567890`). Show a small hint under the search box.
- **Keyboard:** `↑/↓` select a line, `+` / `-` change the selected line's quantity, `Delete` removes it, `Esc` returns focus to search.
- **`-` at quantity 1 removes the line** without a confirmation popup, and shows an **Undo** toast (uses `last_removed`; Undo restores quantity and discount).
- Updates go through Turbo Streams (no full page reload). For typed quantities, debounce ~300ms.
- Minimum quantity 1 (integers), unless products are sold by weight (then decimals allowed; ADAPT).
- Show a stock badge if the quantity exceeds `remaining_quantity`, but do not lose the entered value.
- Live line total and order totals update immediately after each change.

## 13. Sales history, cancel, receipt

- `sales#index`: today's sales by default, filter by date/status/customer, search by invoice number. Columns: invoice, time, customer, subtotal, discount, tax, total, paid, balance, status.
- `sales#show`: items with their discounts, payments, coupon used, status, Reprint receipt, **Receive payment** (if balance due), **Cancel sale**.
- **`Sales::AddPayment` service** (settle a partially paid sale): only for `unpaid`/`partially_paid` sales; in a transaction create `Payment` rows, increase `paid_amount` (cap at total; return change if overpaid in cash), update status (`paid` when balance reaches 0), call `Sales::Accounting.post_payment`. Also reachable from the customer page ("Receive payment").
- **`Sales::Cancel` service**, in one transaction: mark `cancelled` (store reason, user, time), **add back `remaining_quantity`** for each item, post reversing Plutus entries, **release the coupon** (decrement `used_count`, delete the redemption). Only for non-cancelled sales; require a reason and confirmation (destructive action).
- **Receipt:** shop name/address/phone, tax registration no., invoice no, date, cashier, customer (if any), items with quantity/price/line discount, subtotal, discounts (labeled: promotion names, coupon code, manual), tax, **total**, paid by method, **change**, balance due.

## 14. Controllers and routes

```ruby
resource :pos, only: :show, controller: "pos" do
  post   :add_item          # barcode or product_id, optional qty from "5*" prefix
  post   :increment
  post   :decrement
  post   :set_qty
  post   :remove_item
  post   :undo_remove
  post   :set_line_discount      # product_id, type, value
  post   :set_order_discount     # type, value
  post   :apply_coupon           # code
  delete :remove_coupon
  post   :set_customer
  post   :checkout
  delete :clear
end
resources :customers, only: :create          # quick-add, responds to turbo_stream
resources :sales, only: %i[index show] do
  member do
    get  :receipt
    post :cancel
    post :add_payment
  end
end
namespace :admin do      # ADAPT to the app's admin area / auth
  resources :promotions
  resources :coupons
end
```

- `PosController` uses `before_action { @cart = PosCart.new(current_user) }`.
- `add_item` accepts a barcode (`params[:code]`) or `product_id`. Unknown barcode → non-blocking "Product not found" flash.
- Every mutating action re-renders the cart with **Turbo Streams** (cart lines, totals, coupon status, flash) without a full reload.
- `checkout` calls `Sales::Complete`; on success show the receipt (Turbo Frame or redirect) and **"Give back X to customer"**; on `Sales::Complete::Error` / `RecordInvalid` re-render with the message and keep the cart.
- Follow the Turbo conventions from section 4.3: `redirect_to ..., status: :see_other` after successful non-GET actions, `status: :unprocessable_entity` when re-rendering after a validation error.
- Require login. Use strong params for payments: `permit(:payment_method, :amount, :reference)`.
- Admin controllers for promotions and coupons require the admin/manager role of the app, and also use Turbo (Frames/Streams) for a no-reload experience.

## 15. UI: single screen (`/pos`)

**Layout**
- **Left (about 60%):** barcode/search input (always auto-focused), quick-add product tiles (top 10-20 frequent items), search results list.
- **Right (about 40%):** customer selector at top, cart lines, coupon field, totals, and a **big Pay button** at the bottom.

**Barcode/search input**
- Auto-focus on load and **re-focus after every action and after any modal closes** (a Stimulus controller re-focuses it after every Turbo Stream update).
- Barcode scan + Enter → adds product (qty +1 if already in cart). `N*` prefix sets quantity.
- Typing shows instant search results by name/SKU/barcode (debounced Stimulus + Turbo Frame). Click or Enter adds the item.

**Cart line**
- Name, unit price, `-` / qty / `+`, line total, remove (x).
- A small **discount button (%)** opens a compact popover (Turbo Frame): toggle **Amount / %**, value input, Apply, Clear. Enter applies and returns focus to search.
- Small tags under the name: `Promo: Buy 2 Get 1`, `Discount: 5%`, and stock warning if any. Show the original price struck through when discounted.

**Totals block (always visible, re-rendered via Turbo Stream)**
- Subtotal
- Discounts (expandable: line discounts, promotions, coupon, order discount)
- **"Add discount"** button for the whole-sale discount (same Amount/% popover)
- Tax (label with the rate or "Tax (incl.)" when prices include tax)
- **Grand total** (large)

**Coupon**
- One-line input under the cart: type code + Enter → Apply. Shows a green chip `EID10 (-100)` with an `x` to remove, or a red inline reason when invalid.

**Customer selector**
- Search-as-you-type on name/phone (Turbo Frame). Default is "Walk-in customer" (no customer).
- **"+ New customer"** opens a small inline modal (name, phone) → creates via turbo_stream and selects the customer automatically.

**Pay modal** (opens on Pay button or `F12`, rendered in a Turbo Frame)
- Shows the **final Total** in large text, with a small breakdown (discount, tax).
- Payment rows: one amount input per method (Cash, JazzCash, Easypaisa, Card). **Cash is pre-focused.** JazzCash/others show an optional reference field.
- Quick cash buttons: **Exact**, 500, 1000, 5000.
- Live display (Stimulus), recalculated on every keystroke:
  - **Received:** sum of inputs
  - **Change to give back:** `max(received - total, 0)` (green, large)
  - **Balance due:** `max(total - received, 0)` (orange)
- If balance due > 0 and no customer is selected → show "Select a customer to save as partially paid" and disable Confirm (or let them pick the customer inside the modal).
- If change > 0 but it exceeds the cash entered → show an error ("Change can only be given from cash").
- **Enter** confirms. The server recalculates everything; JS is display-only. The Confirm button disables itself after the first click.

**After success**
- Show receipt (print-friendly CSS, 80mm thermal width) with "Change: X" prominent, a Print button, and **"New sale"** which is focused by default so the next barcode scan starts a new sale immediately. The cart is already empty.

**Keyboard shortcuts:** `F2` focus search, `F3` line/order discount, `F4` pick customer, `F8` coupon, `F12` open Pay, `Esc` close modal, `Enter` confirm, `↑/↓` select line, `+`/`-` quantity, `Delete` remove line.

**Design rules:** large touch-friendly buttons, big readable fonts, no confirmation popups except destructive actions, sensible defaults (payment = cash, qty = 1, customer = walk-in).

## 16. Admin screens: promotions and coupons

**Promotions** (`admin/promotions`): index (name, type, scope, target, dates, active toggle), new/edit form with fields that change by type:
- `percent_off` / `amount_off`: value.
- `buy_x_get_y`: buy quantity, free quantity.
- Scope: product (pick product), category (ADAPT), or order (min order amount).
- Start/end date-time, priority, stackable, active.
- Show a plain-language preview, e.g. "Buy 2 get 1 free on Coca Cola".

**Coupons** (`admin/coupons`): index (code, type, value, used/limit, expiry, active), new/edit form, **"Generate code"** button, optional customer restriction, usage limit, per-customer limit, min order, max discount, dates. Show redemption history (sale, customer, amount) on the coupon page.

## 17. Edge cases to handle

- Empty cart: Pay button disabled.
- Double-click / double-submit on Confirm: disable the button after the first click (and guard server-side, e.g. with an idempotency token in the form stored in the cart).
- Two cashiers selling the same item at once: the inventory row lock prevents overselling.
- Two cashiers using the last redemption of a coupon: the coupon row lock ensures only one succeeds.
- Product price/tax changed after being added to the cart: totals reflect the current values at completion; the sale item stores the snapshot.
- Promotion expires or coupon becomes invalid while the cart is open: the calculator drops it and shows the reason; `Sales::Complete` blocks with a clear message rather than silently changing the total at payment time (show the updated total before Pay).
- Discount larger than the line/order amount: clamp to the amount and warn; total never negative.
- A 100% discount makes the total 0: sale completes as `paid` with no payment rows required.
- Overpayment with non-cash methods is rejected.
- Received = 0 with a customer selected → saved as `unpaid` (credit sale).
- Received < 0 or non-numeric input is rejected.
- Deleted/inactive product still in a cart → drop it and warn.
- Decimal precision: use `BigDecimal` / `to_d`; never floats.
- Order-level discount allocation rounding: allocated pieces must sum exactly to the order-level discount.

## 18. Tests (write these)

- `PosCart`: add, increment, decrement (at 1 removes + undo restores), set_qty to zero removes, customer set, coupon set/remove, line and order discount stored.
- `Pricing::Calculate`:
  - line manual discount by percent and by amount
  - order manual discount by percent and by amount, allocated across lines summing exactly
  - `buy_x_get_y` (buy 2 get 1: qty 3 → 1 free, qty 5 → 1 free, qty 6 → 2 free)
  - best-promotion selection per line; stackable promotion
  - coupon: percent with max cap, amount, min order, expired, usage limit, per-customer limit, customer-restricted, invalid code (does not raise)
  - `coupon_stackable_with_promotions = false`
  - tax-exclusive and tax-inclusive, mixed tax rates across lines
  - clamping: discount ≥ amount → total 0, never negative
  - rounding: totals equal the sum of line totals exactly
- `Sales::Complete`:
  - exact cash → status `paid`, change 0, stock reduced
  - total 150, cash 200 → change 50, cash payment stored as 150
  - split cash + JazzCash → two payments, status `paid`
  - partial payment with customer → `partially_paid`, receivable entry created
  - partial payment without customer → raises error, nothing saved
  - insufficient stock → raises error, nothing saved, cart intact
  - overpay by JazzCash only → raises error
  - discounts + tax: `sale_discounts` rows created, item snapshots correct, Plutus entry balanced (debits = credits) in both tax modes
  - coupon: redemption created, `used_count` incremented; last-use race → second fails
  - 100% discount sale completes with no payments
- `Sales::AddPayment`: settles partial sale, status becomes `paid`, receivable cleared.
- `Sales::Cancel`: stock restored, reversing entries posted, coupon released.
- System test (Capybara + Turbo, no `js: true` needed for most since it's server-rendered Turbo, but use a real driver for Stimulus-only interactions like live change calculation): scan barcode → change quantity with `+` → apply 5% line discount → apply coupon → Pay → enter 200 on a 150 total → sees "Change: 50" → confirm → receipt shows discount and tax, with **no full page navigation** happening during the flow.

## 19. Non-functional requirements

- No full-page reload anywhere inside the POS screen; every interaction is a Turbo Frame/Stream update.
- POS interactions should feel instant on a normal connection; avoid N+1 queries on product search (index `barcode`, `sku`, `name`).
- Accessibility: large targets, visible focus, readable contrast.

## 20. Build order

**Phase 0: Hotwire (section 4)**
1. Install Turbo + Stimulus, migrate legacy UJS/Turbolinks, pass the Phase 0 checklist. Commit.

**Phase 1: Foundations**
2. Migrations, models, settings, Plutus account seeds.
3. `Pricing::Calculate` with tests (start here; everything else depends on it).

**Phase 2: Core POS screen**
4. `PosCart` + `PosController` + single-screen UI (search, barcode add, cart, quantity +/- and typed quantity, `N*` prefix, undo) using Turbo Frames/Streams — verify no full page reload happens for any cart action.
5. Line discount and whole-sale discount UI.
6. Tax display and settings.
7. Customer selector + quick-add customer.

**Phase 3: Promotions and coupons**
8. Coupon field + admin coupons screen.
9. Admin promotions screen + automatic promotions in the cart.

**Phase 4: Completing the sale**
10. Pay modal with live change/balance calculation (Stimulus).
11. `Sales::Complete` + `Sales::Accounting` (stock deduction, discounts, tax, payments, coupon redemption, Plutus).
12. Receipt page/print CSS + "New sale" flow.

**Phase 5: Back-office and polish**
13. Sales history/show pages (Turbo).
14. `Sales::AddPayment` (settle partial sales).
15. `Sales::Cancel` (restock, coupon release, reversal).
16. Keyboard shortcuts, polish, tests.

## 21. Out of scope for now (do not build yet, but keep the design open to it)

Hold/resume sales, returns against invoices (must later reverse discounts/tax proportionally), shifts and cash drawer reports, loyalty points, gift cards, multi-branch, offline mode, full roles/permissions (only the `can_override_discount?` hook exists), automatic rounding of the total to the nearest rupee.
