# POS Sale Module: Implementation Spec (Offline-First)

> **Instructions for the AI coding assistant:** Implement this module completely in the existing Rails app. Before writing code, **inspect the existing project** (Rails version, `Gemfile`, JS setup, `db/schema.rb`, `Product`, `Inventory`, `Customer` models, layout, auth, any settings mechanism) and adapt every column/model name below to what actually exists. Where this spec says `# ADAPT`, check the real name.
>
> **Work in phases and commit after each one:**
> 1. **Phase 0: install Hotwire** (section 4). Do not start the sale module until the Phase 0 checklist passes.
> 2. Then follow the build order in section 24.
>
> The POS screen is **offline-first**: the cashier must be able to complete sales with no internet at all, and every action must be instant because it never waits for the network. Read section 5 before designing anything else.

---

## 1. Goal

Build a **very easy, very fast, single-screen sale (POS) module** for a Rails app. The cashier uses it all day, and **customers cannot wait for the internet**, so:

- Every POS action (scan, quantity change, discount, pay, print receipt) works **locally in the browser and is instant**.
- If the internet is down (or flaky), sales are **stored on the device** and **uploaded automatically** when the connection returns.
- **Guiding principle:** scan or search, adjust quantity, (optional discount/coupon), press Pay, enter money received, confirm. Done.

## 2. Existing context

- Rails app with an **inventory module** already built.
- `inventories` table has a `remaining_quantity` column. **When a sale is recorded, `remaining_quantity` must be decreased** by the quantity sold.
- `customers` table exists.
- **`plutus` gem** is installed. Recorded sales must post double-entry accounting entries.
- **Hotwire is NOT installed yet.** It must be installed first (Phase 0).
- Currency: PKR. Payment methods used locally: Cash, JazzCash (also Easypaisa, Card).
- The internet connection at the shop is unstable.

## 3. Core requirements

1. **Offline-first:** the whole sale flow works with no internet. Completed sales are saved on the device and synced to the server later, automatically and safely (no duplicates, no lost sales).
2. The draft cart lives **in the browser** (IndexedDB), not in server cache/session. Nothing about the *draft* touches the server. When the cashier confirms payment, the sale is written to a local **outbox** and uploaded in the background; the server persists it to the database in one transaction.
3. **Customer is optional.** The cashier can pick an existing customer or **quick-add a new one** (name + phone), even offline.
4. **Multiple payment methods on one sale** (e.g. part Cash, part JazzCash).
5. **Change calculation:** on clicking Pay, show a modal with the total and an input for the amount received. Live-display how much to **give back** to the customer.
   - Example: total 150, customer gives 200 → enter 200 → screen shows **Change: 50**.
   - Example: total 200, customer gives 200 → Change: 0.
6. **Sale statuses:**
   - `paid` (completed): full amount paid.
   - `partially_paid`: some amount paid, balance remains. **Requires a customer.**
   - `unpaid`: nothing paid. **Requires a customer.**
   - `cancelled`: voided/cancelled after completion (online only, see section 20).
7. **Partially paid / unpaid sales must be linked to a customer**; fully paid sales may be walk-in (no customer).
8. **Stock:** `remaining_quantity` is decreased when the sale is recorded on the server. On the device, stock is shown as a **warning only** (it may be stale while offline); a sale that was already handed over is never rejected for stock reasons, it is **flagged for review** instead.
9. **Discounts and promotions:** per-product (line) discount, whole-sale (order) discount, automatic promotions, and coupons (section 6).
10. **Sales tax** per product on the discounted amount, tax-exclusive or tax-inclusive prices.
11. **Quantity can be increased/decreased very easily** (section 16).
12. **Accounting:** every recorded sale posts Plutus entries (revenue, discounts, tax payable, receivable for the unpaid balance, COGS/inventory), **dated on the day of the sale, not the day it synced**.
13. **Hotwire** (Turbo + Stimulus) is used across the app so pages update without full reloads; the POS screen itself is a Stimulus-driven client-side screen.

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

**Vendor every JS dependency locally** (`bin/importmap pin <pkg> --download`, or bundle via npm). The POS must never load scripts from a CDN, because CDN files are unavailable offline.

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
6. Use **Turbo Frames** for in-page pieces (modals, inline forms, search-as-you-type lists) and **Turbo Streams** for updating flash messages and lists after form submissions.

### 4.4 Phase 0 checklist (must pass before continuing)

- App boots; `bin/rails test` (or the existing suite) still passes.
- Every existing page still loads; every existing form still saves and shows validation errors.
- Delete/confirm buttons still work; date pickers/selects/charts still initialize after navigation.
- Turbo Drive is enabled at least for the new sales/admin sections; navigation there does not do a full page reload.
- Stimulus loads a sample controller.
- No scripts load from external CDNs.

## 5. Architecture: offline-first

### 5.1 Overview

```
Browser (POS screen)                                      Rails server
+---------------------------------------------+           +--------------------------------+
| Stimulus controllers (UI)                   |           | GET  /pos            (POS shell)|
| pricing.js  (discounts, promos, tax)        |  online   | GET  /pos/bootstrap  (catalog)  |
| IndexedDB:                                  |<--------->| POST /pos/sync       (upload)   |
|   products, customers, promotions, meta,    |  when     | GET  /pos/ping                  |
|   cart (draft), outbox_sales, outbox_customers|  avail.  | Sales::Import (transaction)     |
| Service Worker: caches app shell + assets   |           | Plutus, stock, coupons, flags   |
+---------------------------------------------+           +--------------------------------+
```

- **All POS logic runs in the browser** against local data. The network is only used **in the background** to (a) download the catalog and (b) upload finished sales.
- A completed sale is **first saved locally** (instant), then synced. Even when the connection is "up but terrible", the cashier never waits.
- This design **replaces** the earlier idea of a server-side cache cart and Turbo-Stream cart re-rendering. Hotwire is used everywhere else in the app (sales history, admin, customers, review queue).

### 5.2 What works offline and what needs internet

| Works offline | Needs internet |
|---|---|
| Barcode scan, search, quick-add tiles | First-time setup (first login + catalog download) |
| Cart, quantity, line and order discounts | Coupons (unless `allow_coupons_offline`, section 7) |
| Automatic promotions (from cached rules), tax | Cancel a sale, receive payment on an old sale |
| Select existing customer / add new customer | Admin screens (promotions, coupons, review queue) |
| Pay modal, change calculation, complete sale | Sales history from other devices |
| Print / reprint receipt (rendered on the device) | Live stock numbers from the server |
| "This device" sales list for today | |

### 5.3 Browser and device requirements

- **HTTPS is required** in production (service workers and persistent storage only work on secure origins; `localhost` is fine in development). If the shop server is HTTP-only, tell the user.
- Recommend **Chrome or Edge** on the POS machine, installed as a PWA. Safari/iOS has weaker Background Sync and stricter storage eviction, so the app must **not depend on Background Sync** (use timers plus `online` events, section 8.6).
- The user must open the POS **once online** (after login and catalog download) before it can work offline.

## 6. Pricing rules (single source of truth)

All price math lives in **one JavaScript module: `pricing.js`** (section 13), used by the cart, the Pay modal, and the receipt. Because the cashier's device is the authority while offline, the sale payload carries the calculated numbers and the server **verifies their arithmetic** and **flags anomalies** (section 11).

**Calculation order (do not change):**

1. **Line gross** = `unit_price × quantity`.
2. **Promotions** (automatic): for each line, the single best applicable line-scope promotion (largest discount) applies. Then order-scope promotions apply.
3. **Manual line discount** (cashier): applied to the line amount remaining after its promotion. Percent (0-100) or fixed amount. Never below 0.
4. **Coupon** (one per sale): applied to the running order amount after steps 2-3. Capped by the coupon's max discount and by the remaining amount.
5. **Manual order discount** (cashier): applied after the coupon. Percent or fixed amount. Never below 0.
6. **Order-level discounts (order promotions, coupon, manual order discount) are allocated across lines proportionally** to each line's remaining amount, using **largest-remainder rounding** so allocated pieces sum exactly to the order-level discount.
7. **Tax** per line on the final discounted line amount `N = gross - all discounts`:
   - **Tax-exclusive** (`prices_include_tax = false`): `tax = round(N × rate / 100)`, `line_total = N + tax`.
   - **Tax-inclusive** (`prices_include_tax = true`): `tax = round(N × rate / (100 + rate))`, `line_total = N`.
8. **Sale totals:** `subtotal = Σ gross`, `discount = Σ all discounts`, `tax = Σ line tax`, `total = Σ line_total`.

**Rounding:** 2 decimals, round half up. In JavaScript **never use floating-point money math directly**: work in integer paisa (`Math.round(amount * 100)`) or use a small decimal library vendored locally.

**Rules:**
- **Promotions:** per line, only the best single promotion applies unless a promotion is `stackable`. Buy-X-Get-Y free units are still sold units (they reduce stock).
- **Coupon vs promotions:** setting `coupon_stackable_with_promotions` (default `true`). If `false`, a coupon is rejected when any promotion applied.
- **Manual discount limit:** setting `max_cashier_discount_percent` (default 10). Above it, the UI requires `can_override_discount` (a flag in the bootstrap data for the current user; currently `true` for everyone so roles can be added later). Discounts above the limit are also flagged on sync.
- Never allow a negative total, a discount larger than the amount, or a price below zero.
- Optional non-blocking warning when a discounted line sells below cost (the device does not receive `cost`, so this check is done on the server during sync and flagged).

## 7. Settings

Use the app's existing settings mechanism, or create a single-row `pos_settings` table / `PosSetting` model. Settings are sent to the device in the bootstrap response.

| Key | Default | Meaning |
|---|---|---|
| `prices_include_tax` | `false` | Whether product selling prices already include tax |
| `default_tax_rate` | `0` | Default tax % for new products |
| `max_cashier_discount_percent` | `10` | Above this, `can_override_discount` is required |
| `coupon_stackable_with_promotions` | `true` | Allow a coupon on top of automatic promotions |
| `allow_coupons_offline` | `false` | If true, coupons are validated against the cached coupon list while offline (usage limits can't be verified until sync) |
| `price_drift_tolerance_percent` | `0` | On sync, flag a sale if the unit price differs from the current server price by more than this |
| `clock_skew_warning_minutes` | `5` | Warn if the device clock differs from the server by more than this |
| `synced_sales_retention_days` | `7` | How long synced sales stay in the device's local history |
| `shop_name`, `shop_address`, `shop_phone`, `tax_registration_no` | | Shown on the receipt |

## 8. Offline design in detail

### 8.1 Local storage (IndexedDB)

Use the small `idb` wrapper (vendored locally) or Dexie. Create `app/javascript/pos/db.js`. Keep a `DB_VERSION` and write upgrade handlers so schema changes never wipe unsynced sales.

| Store | Key | Notes |
|---|---|---|
| `products` | `id` | name, name_lc, sku, barcode, price, tax_rate, remaining_quantity, category_id, active, updated_at. Indexes on `barcode`, `sku`, `name_lc`. **Do not store cost price on the device.** |
| `customers` | `id` or `client_uuid` | name, phone, synced (bool). Offline-created customers get `client_uuid` and a temporary local key |
| `promotions` | `id` | running promotion rules |
| `coupons` | `id` | only if `allow_coupons_offline` |
| `meta` | `key` | `device_code`, `invoice_seq`, `last_sync_at`, `catalog_version`, `clock_offset_ms`, `settings`, `current_user` |
| `cart` | `"draft"` | the single in-progress cart (see section 12) |
| `outbox_sales` | `client_uuid` | full sale payload + `status` (`pending`, `syncing`, `synced`, `failed`), `attempts`, `last_error`, `created_at`, `synced_at`, `server_invoice_no`, `warnings`. Index on `status` |
| `outbox_customers` | `client_uuid` | customers created on this device, waiting to sync |

**Rules:**
- Call `navigator.storage.persist()` at startup so the browser does not evict the data.
- **A sale is never deleted locally until the server confirms it** (`synced`). Synced sales are kept for `synced_sales_retention_days`, then pruned.
- **Logging out must NOT clear IndexedDB.** If there are unsynced sales, show a strong warning on logout ("3 sales are not uploaded yet"). Recommend blocking logout until synced, or require explicit confirmation.
- Provide an **"Export unsynced sales (JSON)"** button on the outbox screen as an emergency backup.
- Only one POS tab at a time: use the Web Locks API (`navigator.locks.request("pos-tab", { ifAvailable: true }, ...)`); a second tab shows "POS is already open in another tab".

### 8.2 Catalog sync (bootstrap, delta updates)

`GET /pos/bootstrap?since=<server_time>&page=<n>` returns:

```json
{
  "server_time": "2026-09-21T10:15:30Z",
  "device": { "code": "A", "last_invoice_seq": 122 },
  "settings": { "...": "..." },
  "user": { "id": 5, "name": "Ali", "can_override_discount": true },
  "products": [ { "id": 1, "name": "...", "sku": "...", "barcode": "...", "price": "100.00", "tax_rate": "17.00", "remaining_quantity": 40, "category_id": 3, "active": true } ],
  "deleted_product_ids": [ 7, 9 ],
  "customers": [ { "id": 12, "name": "...", "phone": "..." } ],
  "promotions": [ { "id": 4, "...": "..." } ],
  "coupons": [],
  "next_page": null
}
```

- **First run:** full download, paginated (about 1,000 products per page) with a progress bar ("Downloading products 1,200 / 5,000"). The POS is unusable until the first bootstrap completes.
- **Later runs:** send `since` and receive only changes. A product counts as changed if **the product or its inventory row** changed (`products.updated_at` OR `inventories.updated_at`). `# ADAPT`
- **Refresh schedule:** on POS load, when the connection returns, every 5 minutes while online, and after each successful sync (to refresh stock numbers).
- **Do not send cost prices** or other sensitive fields to the device.
- Customers: cache all if the table is small; if it is very large (over ~50,000), cache recently active customers and search the rest online. `# ADAPT`
- After the device records its own sale locally, **decrement the local `remaining_quantity`** for the sold products so the device's stock warnings stay reasonable until the next refresh.
- Product search runs **locally** (barcode exact match via index, name/SKU search over an in-memory array), so it is instant and works offline.

### 8.3 Connection detection

`navigator.onLine` is unreliable (Wi-Fi connected but no internet). Use a real check:

- `GET /pos/ping` with `cache: "no-store"` and a **3-second timeout** (`AbortController`). Success = online.
- Run it on load, on the `online`/`offline` events, every 15 seconds when idle, and with backoff (10s → 60s) while there are unsynced sales.
- Connection state: `online`, `offline`, `syncing`. This drives the header indicator (section 18). **Sale completion never waits on this check.**

### 8.4 Completing a sale (local first)

When the cashier confirms payment, in **one IndexedDB transaction**:

1. Recalculate pricing with `pricing.js` from the local cart and catalog.
2. Validate: cart not empty; change only from cash; customer present if `paid < total`; manual discount within limits (or override allowed).
3. Increment `meta.invoice_seq` and build `invoice_no = "INV-<device_code>-<seq padded to 6>"` (section 8.5).
4. Generate `client_uuid` (`crypto.randomUUID()`).
5. Build the **sale payload** (section 9.1) with `sold_at` = now corrected by `clock_offset_ms`, and write it to `outbox_sales` with `status: "pending"`.
6. Clear the draft cart. Decrement local stock.
7. Show the receipt and "Give back X to customer", and focus the barcode input ready for the next sale.
8. **After** that, trigger a background sync attempt. Nothing in steps 1-7 waits on the network.

### 8.5 Invoice numbers and device codes

- Each browser/device gets a **device code** (`A`, `B`, ...) from the server on first bootstrap (`PosDevice`). Invoice numbers are `INV-A-000123`, generated locally, so they are unique across devices with no server round-trip and can be printed on the receipt immediately.
- `invoice_seq` lives in IndexedDB. On bootstrap, `seq = max(local_seq, device.last_invoice_seq)` so a fresh browser profile continues after the last known number.
- If browser storage is cleared, the device receives a **new device code**; this is fine.
- If the server finds an invoice number conflict for a *different* `client_uuid`, it assigns a suffixed number (`INV-A-000123-R1`), returns it, flags the sale for review, and the client updates its local record.

### 8.6 Sync loop (outbox to server)

Sync is triggered by: app load, the `online` event, a successful ping when there are pending items, a **30-second timer while anything is pending**, right after each sale, and a manual **"Sync now"** button. Background Sync API may be used as an extra where supported, but the timer path is mandatory.

Algorithm (`app/javascript/pos/sync.js`):

1. Skip if a sync is already running (mutex) or ping fails.
2. Load pending `outbox_customers` and `outbox_sales` (FIFO by `created_at`). Mark the batch `syncing`. Send at most 20 sales per request.
3. `POST /pos/sync` with a **30-second timeout**, `X-CSRF-Token` header, and `credentials: "same-origin"`.
4. Apply results per sale:
   - `synced`, `duplicate`, `needs_review` → mark `synced`, store `server_invoice_no` and `warnings`.
   - `rejected` (validation/arithmetic failure) → mark `failed` with `last_error`; **keep it locally**, do not auto-retry, show a red banner (section 18).
5. Apply the customer id mappings (`client_uuid` → real `id`) to the local customers store.
6. **Network errors, timeouts, 5xx, 429** → set back to `pending`, increment `attempts`, exponential backoff (5s, 10s, 20s ... max 5 min). **Never mark failed** because of a network problem.
7. **401/403 (session expired)** → stop syncing, keep everything, show "Please log in again to upload N sales". After login, sync resumes automatically.
8. The next sync after a timeout is safe because the server is **idempotent** on `client_uuid` (section 9.2).

### 8.7 Service worker (app shell)

Create `public/service-worker.js` (scope `/`) and a web app manifest (`public/manifest.webmanifest` + icons). Register the worker when a user is logged in.

- **Precache** the POS shell and every asset the POS needs: stylesheets, all JS (including every Stimulus controller and importmap-pinned module), fonts, icons. Since asset filenames are fingerprinted, generate the list dynamically (for example a `GET /pos/precache.json` endpoint that lists the current asset URLs) and use it in the worker's `install` step. Fetch must fail loudly if any asset is missing.
- **Strategy:**
  - `/assets/*`, `/packs/*`, icons, fonts → **cache-first**.
  - Navigation to `/pos` → **network-first with a 3-second timeout, fall back to the cached shell**.
  - Other navigations while offline → serve a cached `/offline.html` ("This page needs internet. Go back to POS").
  - `/pos/bootstrap`, `/pos/sync`, `/pos/ping` and any non-GET → **network only, never cached** (the client handles failures).
- The POS HTML shell must **not embed per-user data** or business data; everything comes from IndexedDB. Use Turbo cache control on the POS page (`<meta name="turbo-cache-control" content="no-cache">`).
- **Never auto-reload** the page when a new worker version is available (it could interrupt a sale). Show a small "Update available, refresh when done" notice; activate on the next page load.
- Version cache names (`pos-shell-v<N>`) and delete old caches on `activate`.
- Keep the CSRF token fresh: the sync request should use the token from a page load; if the server returns 422/invalid token, fetch a new token via `GET /pos/session` (returns `csrf_token` and the user) and retry once.

## 9. Sync protocol

### 9.1 Sale payload (client to server)

All money values are strings with 2 decimals. Order-level and line-level discounts are both recorded. Payments are **net amounts** (cash received minus change).

```json
{
  "device_code": "A",
  "customers": [
    { "client_uuid": "uuid", "name": "Ahmed", "phone": "0300..." }
  ],
  "sales": [
    {
      "client_uuid": "uuid-v4",
      "invoice_no": "INV-A-000123",
      "cashier_id": 5,
      "sold_at": "2026-09-21T10:15:30+05:00",
      "created_offline": true,
      "customer_id": 12,
      "customer_client_uuid": null,
      "prices_include_tax": false,
      "coupon": { "id": 3, "code": "EID10" },
      "subtotal": "300.00", "discount": "30.00", "tax": "45.90", "total": "315.90",
      "paid_amount": "315.90", "change_given": "84.10",
      "lines": [
        {
          "product_id": 1, "quantity": 3, "unit_price": "100.00", "gross_total": "300.00",
          "discount": "30.00", "tax_rate": "17.00", "tax_amount": "45.90", "line_total": "315.90",
          "discounts": [
            { "kind": "promotion", "source_id": 4, "label": "Buy 2 Get 1", "value_type": null, "value": null, "amount": "20.00" }
          ]
        }
      ],
      "order_discounts": [
        { "kind": "coupon", "source_id": 3, "label": "EID10", "value_type": "percent", "value": "10.00", "amount": "10.00" }
      ],
      "payments": [
        { "payment_method": "cash", "amount": "315.90", "reference": null }
      ]
    }
  ]
}
```

### 9.2 Response and idempotency

```json
{
  "server_time": "2026-09-21T10:20:00Z",
  "customers": [ { "client_uuid": "uuid", "id": 99 } ],
  "results": [
    {
      "client_uuid": "uuid-v4",
      "status": "synced",
      "sale_id": 101,
      "invoice_no": "INV-A-000123",
      "warnings": [],
      "error": null
    }
  ]
}
```

`status` is one of `synced`, `duplicate` (this `client_uuid` already exists, return the existing sale), `needs_review` (saved, but flagged), `rejected` (not saved; `error` explains).

- **Idempotency is mandatory:** `sales.client_uuid` has a **unique index**. Retrying the same sale any number of times must never create a second sale, deduct stock twice, or post accounting twice. Rescue `ActiveRecord::RecordNotUnique` and return `duplicate`.
- Each sale is processed in **its own transaction**. One bad sale must not block the others in the batch.
- Customers are processed first. A sale referencing a `customer_client_uuid` that failed to sync is `rejected` with a retryable error ("customer not synced yet"); the client keeps it `pending`.
- Only `ping`, `bootstrap`, `sync`, and `session` are needed for the POS; all require login.

## 10. Database migrations

```ruby
class CreateSalesModule < ActiveRecord::Migration[7.1]   # ADAPT version
  def change
    create_table :pos_devices do |t|
      t.string   :code, null: false, index: { unique: true }   # A, B, C...
      t.string   :name
      t.datetime :last_seen_at
      t.datetime :last_sync_at
      t.integer  :last_invoice_seq, null: false, default: 0
      t.integer  :pending_count, null: false, default: 0       # reported by the device on ping/sync
      t.timestamps
    end

    create_table :sales do |t|
      t.string     :client_uuid, null: false, index: { unique: true }   # idempotency key
      t.string     :invoice_no, null: false, index: { unique: true }
      t.references :pos_device, foreign_key: true, null: true
      t.references :customer, foreign_key: true, null: true       # optional
      t.references :user, null: false, foreign_key: true          # cashier
      t.references :synced_by, foreign_key: { to_table: :users }, null: true
      t.integer    :status, null: false, default: 0
      t.decimal    :subtotal,     precision: 12, scale: 2, null: false, default: 0  # sum of line gross
      t.decimal    :discount,     precision: 12, scale: 2, null: false, default: 0  # total of ALL discounts
      t.decimal    :tax,          precision: 12, scale: 2, null: false, default: 0
      t.decimal    :total,        precision: 12, scale: 2, null: false, default: 0
      t.decimal    :paid_amount,  precision: 12, scale: 2, null: false, default: 0  # applied to the sale (excludes change)
      t.decimal    :change_given, precision: 12, scale: 2, null: false, default: 0
      t.boolean    :prices_include_tax, null: false, default: false                 # snapshot of the setting
      t.string     :coupon_code
      t.datetime   :sold_at, null: false                          # when the sale really happened (device time, clock-corrected)
      t.datetime   :synced_at                                     # when the server received it
      t.boolean    :created_offline, null: false, default: false
      t.boolean    :needs_review, null: false, default: false
      t.text       :review_notes                                  # ADAPT: jsonb array if using PostgreSQL
      t.references :reviewed_by, foreign_key: { to_table: :users }, null: true
      t.datetime   :reviewed_at
      t.text       :note
      t.text       :cancel_reason
      t.references :cancelled_by, foreign_key: { to_table: :users }, null: true
      t.datetime   :cancelled_at
      t.timestamps
    end
    add_index :sales, :status
    add_index :sales, :sold_at
    add_index :sales, :needs_review

    create_table :sale_items do |t|
      t.references :sale,    null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.integer    :quantity, null: false                                   # ADAPT: decimal if sold by weight
      t.decimal    :unit_price,  precision: 12, scale: 2, null: false       # SNAPSHOT of price at time of sale
      t.decimal    :unit_cost,   precision: 12, scale: 2, null: false, default: 0  # SNAPSHOT for COGS (filled by the SERVER at sync)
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
      t.string     :source_type            # "Promotion" / "Coupon"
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

    add_column :products,  :tax_rate, :decimal, precision: 5, scale: 2, default: 0, null: false  # ADAPT: skip if it exists
    add_column :customers, :client_uuid, :string                                                 # offline-created customers
    add_index  :customers, :client_uuid, unique: true
  end
end
```

> **Important:** the payments column is `payment_method`, not `method` (`method` clashes with `Object#method`).
>
> Prefer also creating a `stock_movements` table (product_id, sale_id, quantity_change, reason, created_at) as an audit trail. Recommended, not mandatory.
>
> `products.tax_rate` is a percent (e.g. `17.0`). `0` means tax-free. Pre-fill new products with the `default_tax_rate` setting in the product form.
>
> `sales.invoice_no` no longer comes from the database id; it is generated on the device (section 8.5).

## 11. Server: sync endpoint and `Sales::Import`

### 11.1 Controller

`Pos::SyncController#create` (or `PosController#sync`): requires login, permits the payload, then:

1. Find or create the `PosDevice` by `device_code`; update `last_seen_at`, `last_sync_at`, `pending_count`.
2. Import customers (`Customers::Import`): match by `client_uuid`; else if a customer with the same **phone** exists, link to that existing customer and return its id (avoids duplicates); else create with `client_uuid`.
3. For each sale (ordered by `sold_at`), call `Sales::Import.new(payload:, synced_by: current_user).call` and collect results.
4. Render the response from section 9.2. Always respond `200` with per-sale results (use HTTP errors only for auth or malformed requests).

`GET /pos/ping` → `{ "server_time": ... }` (accepts optional `pending_count` param to update the device). `GET /pos/session` → fresh CSRF token and current user.

### 11.2 `Pricing::Verify` (server-side arithmetic check)

Given the payload, recompute and compare (tolerance 0.01 on totals, exact per-line rounding):
- Per line: `gross_total = unit_price × quantity`; tax and `line_total` from `gross_total - discount`, `tax_rate`, and `prices_include_tax` using the section 6 formulas.
- `Σ line discounts (line + allocated order shares) = sale.discount`, and equals the sum of the `discounts` and `order_discounts` amounts.
- `subtotal = Σ gross_total`, `tax = Σ tax_amount`, `total = Σ line_total`.
- `paid_amount = Σ payments.amount`, `paid_amount <= total`, `change_given >= 0`.
- No negative amounts; discount ≤ gross per line.

Failure → the sale is `rejected` (data is inconsistent, likely a bug or tampering). Keep the error message specific.

### 11.3 `Sales::Import` (replaces the old server-side "complete" service)

File: `app/services/sales/import.rb`. **The sale already happened**, so the server records it rather than second-guessing it: it **accepts the device's prices and totals** if the arithmetic is consistent, and **flags** anything unusual in `review_notes` (setting `needs_review = true`). It rejects only when the data is invalid or inconsistent.

Steps:

1. **Idempotency:** if a sale with this `client_uuid` exists → return `duplicate` with the existing sale.
2. Run `Pricing::Verify`. Failure → `rejected`.
3. Resolve customer (`customer_id` or mapped `customer_client_uuid`), cashier (`cashier_id` must be a valid user, otherwise use the syncing user and flag), and the `PosDevice`.
4. Inside `ActiveRecord::Base.transaction`:
   1. Create the `Sale` with the payload values, `status` derived by the server (`paid` if `paid_amount >= total`, `unpaid` if `paid_amount == 0`, else `partially_paid`), `sold_at`, `synced_at = Time.current`, `created_offline`, `synced_by`.
   2. For each line, **lock inventory rows in ascending `product_id` order** (avoids deadlocks): `Inventory.lock.find_by!(product_id:)`. Decrease `remaining_quantity`. If stock is insufficient, **still record the sale** (goods already handed over): allow negative stock so numbers reconcile after the next stock-in; if the DB or model forbids negatives, clamp at 0. Either way add a note like `"Stock shortfall: Coke (needed 5, had 3)"`. If a product has multiple inventory rows (batches), deduct oldest first. `# ADAPT`
   3. Create `SaleItem` rows with the device's snapshot values and **`unit_cost` filled from the server's current product cost** (the device never receives cost).
   4. Create `SaleDiscount` rows (line-level linked to their `sale_item`, order-level without).
   5. **Coupon:** `Coupon.lock.find(id)`, re-run `check`; create `CouponRedemption` and increment `used_count`. If the coupon is now invalid (expired, limit exceeded, wrong customer), **still record it** and add a review note.
   6. Create `Payment` rows (net amounts) with `user`.
   7. `Sales::Accounting.post_sale(sale)` (section 14), dated by `sold_at`.
   8. Update `PosDevice.last_invoice_seq` if higher.
5. Rescue `ActiveRecord::RecordNotUnique` on `client_uuid` → `duplicate`. On `invoice_no` conflict for a different `client_uuid` → append `-R1`, `-R2`... and flag.
6. Return `synced`, or `needs_review` if any note was added.

**Flag as `needs_review`** (each adds a human-readable line to `review_notes`):
- unit price differs from the current server price beyond `price_drift_tolerance_percent`;
- a promotion or coupon is no longer valid / usage limit exceeded;
- manual discount above `max_cashier_discount_percent`;
- stock shortfall;
- a line sold below cost (server knows cost);
- customer matched to an existing customer by phone;
- invoice number conflict;
- `sold_at` differs from server time by more than `clock_skew_warning_minutes`, or is in the future;
- unpaid/partially paid sale without a customer (validation is skipped when `needs_review` is set);
- cashier id invalid.

## 12. Client-side cart

File: `app/javascript/pos/cart.js` (state) with Stimulus controllers on top. The draft is saved to IndexedDB (`cart` store, key `"draft"`) **on every change**, so a browser refresh or crash never loses the cart.

```js
{
  items: { "<product_id>": { qty: 2, discountType: null, discountValue: null } },
  customer: { id: 12 } | { clientUuid: "..." } | null,
  orderDiscount: { type: null, value: null },   // "percent" | "amount"
  coupon: null,                                  // { id, code, ...definition } fetched online, or from cached coupons
  lastRemoved: null                              // for Undo
}
```

- Store IDs and inputs only. **Prices are re-read from the local catalog** on every render.
- Methods: `add(productId, qty = 1)` (existing line → increase), `increment`, `decrement` (at 1 removes the line and stores it in `lastRemoved`), `setQty`, `remove`, `undoRemove`, `setLineDiscount`, `setOrderDiscount`, `applyCoupon(code)`, `removeCoupon`, `setCustomer`, `clear`.
- `pricing.calculate(cart, catalog, settings)` returns the result used by every view (section 13).
- **Coupons:** online → `GET /pos/coupons/:code?order_amount=&customer_id=` validates against the server (live usage counts) and returns the definition, which is stored in the cart; totals are then computed locally. If offline and `allow_coupons_offline` is `false` → the coupon field is disabled with "Coupons need internet". If offline and the setting is `true` → validate against the cached coupon list. If the connection drops after the coupon was validated, the sale still proceeds; the server re-validates on sync.

## 13. Pricing calculator (`pricing.js`) and verification

File: `app/javascript/pos/pricing.js`. **Pure functions, no DOM, no network.** Implements section 6 exactly and returns:

```js
{
  lines: [{ productId, quantity, unitPrice, grossTotal,
            promotion, promotionDiscount,
            manualDiscount, manualType, manualValue,
            orderShare, discount, taxRate, taxAmount, lineTotal, stockWarning }],
  subtotal, discount, tax, total,
  orderDiscounts: [{ kind, sourceId, label, valueType, value, amount }],
  couponError, warnings
}
```

Details:
- **Best-promotion selection** per line among running promotions matching product/category. `percent_off` = `gross × value%`. `amount_off` = `value × quantity` (capped at gross). `buy_x_get_y` = `floor(qty / (buy_qty + get_qty)) × get_qty × unitPrice`.
- **Order-scope promotions:** applies if the amount after line promotions/manual discounts ≥ `min_order_amount`.
- **Manual discounts:** validate ranges (percent 0-100, amount ≤ remaining). Invalid → ignored with a warning.
- **Invalid/ineligible coupon:** do not throw; set `couponError` and leave it out of totals.
- Allocation of order-level discounts uses largest-remainder rounding.
- Deterministic and idempotent. Use integer paisa internally.

**Keeping JS and the server's verification in agreement:** create shared **golden test cases** in `test/fixtures/files/pricing_cases.json`: an array of `{ name, input (cart, catalog, settings), expected (full result) }` covering every rule in section 6. A JS test (`node --test`, Vitest, or Jest, whichever the project has) asserts `calculate(input) == expected`; a Ruby test asserts `Pricing::Verify` **accepts** the sale payload built from `expected` and **rejects** mutated versions (wrong tax, wrong total, discount sum mismatch).

## 14. Plutus accounting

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

**Both entries use `date: sale.sold_at.to_date`** (the real sale date), not the sync date, so offline sales land in the correct day and period.

**Entry 1: Revenue** (`commercial_document: sale`)

```
gross_revenue = sale.total + sale.discount - sale.tax     # works for tax-exclusive AND tax-inclusive

Debits:  one per payment (account by method, net amount)
         Accounts Receivable         = sale.balance_due   (if > 0)
         Sales Discounts             = sale.discount      (if > 0)
Credits: Sales Revenue               = gross_revenue
         Sales Tax Payable           = sale.tax           (if > 0)
```

Debits = `total + discount`, credits = `(total + discount - tax) + tax`. Plutus rejects unbalanced entries, so this must hold exactly.

**Entry 2: COGS** (skip if cost is 0)
- Debit: **Cost of Goods Sold**, Credit: **Inventory**, amount = `sum(unit_cost * quantity)`

### `Sales::Accounting.post_payment(sale, payment)` (when a customer pays a remaining balance later)
- Debit: payment method account, Credit: **Accounts Receivable**.

### Reversal (for cancellation)
- Post reversing entries (swap debits and credits). Never delete Plutus entries.

## 15. Models

```ruby
class Sale < ApplicationRecord
  belongs_to :customer, optional: true
  belongs_to :user
  belongs_to :pos_device, optional: true
  belongs_to :synced_by, class_name: "User", optional: true
  belongs_to :cancelled_by, class_name: "User", optional: true
  has_many :sale_items,     dependent: :restrict_with_error
  has_many :sale_discounts, dependent: :restrict_with_error
  has_many :payments,       dependent: :restrict_with_error
  has_one  :coupon_redemption, dependent: :restrict_with_error

  enum :status, { unpaid: 0, partially_paid: 1, paid: 2, cancelled: 3 }

  validates :client_uuid, :invoice_no, :sold_at, presence: true
  validates :customer, presence: true, if: -> { (unpaid? || partially_paid?) && !needs_review? }

  scope :needing_review, -> { where(needs_review: true, reviewed_at: nil) }

  def balance_due = total - paid_amount
end

class PosDevice < ApplicationRecord
  has_many :sales
  validates :code, presence: true, uniqueness: true
  def self.next_code   # "A".."Z", then "AA"...
  end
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

  # Returns [true, nil] or [false, "reason"]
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

Also `Coupon.generate_code` (random, 8 chars, uppercase, no ambiguous characters).

## 16. Quantity: increase / decrease must be effortless

This is the most-used interaction, so make it very fast (all local, no network):

- Each cart line has large **`-`** and **`+`** buttons (touch friendly), with the quantity between them.
- **Clicking/tapping the quantity** selects all text so the cashier can type a new number and press Enter (focus returns to the search/barcode input).
- **Scan the same item again = +1** (never a new line).
- **Quantity prefix in the search box:** typing `5*` then scanning/selecting a product adds 5 units (e.g. `5*8901234567890`). Show a small hint under the search box.
- **Keyboard:** `↑/↓` select a line, `+` / `-` change the selected line's quantity, `Delete` removes it, `Esc` returns focus to search.
- **`-` at quantity 1 removes the line** without a confirmation popup and shows an **Undo** toast (uses `lastRemoved`; Undo restores quantity and discount).
- Minimum quantity 1 (integers), unless products are sold by weight (then decimals allowed; ADAPT).
- Show a stock badge if the quantity exceeds the (possibly stale) local `remaining_quantity`, but never block.
- Line totals and order totals re-render immediately after each change.

## 17. Routes and controllers

```ruby
resource :pos, only: :show, controller: "pos" do
  get  :bootstrap
  post :sync
  get  :ping
  get  :session
  get  :precache          # JSON list of assets for the service worker
  get  "coupons/:code", action: :coupon
end
get "offline", to: "pages#offline"          # cached offline.html fallback
resources :customers                          # normal CRUD with Turbo
resources :sales, only: %i[index show] do
  member do
    get  :receipt
    post :cancel
    post :add_payment
    post :mark_reviewed
  end
end
namespace :admin do      # ADAPT to the app's admin area / auth
  resources :promotions
  resources :coupons
  resources :pos_devices, only: %i[index edit update]
  resources :sale_reviews, only: %i[index]   # sales needing review
end
```

- The old server-side cart routes (`add_item`, `increment`, `checkout`, ...) are **not needed**: those actions run in the browser.
- Require login on everything. Use strong params for the sync payload. Admin controllers require the admin/manager role of the app.
- `sales#index/show`, admin CRUD, and the review queue use **Turbo Frames/Streams** (search-as-you-type filters, inline actions, flash updates) with the redirect/422 conventions from section 4.3.

## 18. UI: single screen (`/pos`)

**Layout**
- **Header:** shop/cashier, **connection and sync indicator**, "Sync now".
- **Left (about 60%):** barcode/search input (always auto-focused), quick-add product tiles (top 10-20 frequent items), search results list.
- **Right (about 40%):** customer selector at top, cart lines, coupon field, totals, and a **big Pay button** at the bottom.

**Connection and sync indicator (always visible)**
- 🟢 **Online** (and "All sales uploaded")
- 🟡 **Syncing... (N)**
- 🔴 **Offline: sales are saved on this device** (with the count waiting: "3 waiting to upload")
- A red banner if any sale is `failed`: "1 sale could not be uploaded. Tap to review." → outbox screen.
- Clicking the indicator opens the **outbox screen**: list of local sales with status, invoice no, total, time, attempts, last error; buttons **Retry**, **Sync now**, **Export unsynced (JSON)**.
- Toast after a successful sync: "3 sales uploaded". Show a warning banner if the device clock is off by more than `clock_skew_warning_minutes`.
- Use `Stimulus` controllers with `outlet`/custom events (`pos:sync-state`) to update the indicator from `sync.js`.

**Barcode/search input**
- Auto-focus on load and **re-focus after every action and after any modal closes**.
- Barcode scan + Enter → adds product (qty +1 if already in cart). `N*` prefix sets quantity.
- Typing shows instant local search results by name/SKU/barcode (in-memory, debounced 100 ms). Click or Enter adds the item.

**Cart line**
- Name, unit price, `-` / qty / `+`, line total, remove (x).
- A small **discount button (%)** opens a compact popover: toggle **Amount / %**, value input, Apply, Clear. Enter applies and returns focus to search.
- Small tags under the name: `Promo: Buy 2 Get 1`, `Discount: 5%`, stock warning. Show the original price struck through when discounted.

**Totals block (always visible)**
- Subtotal
- Discounts (expandable: line discounts, promotions, coupon, order discount)
- **"Add discount"** button for the whole-sale discount (same Amount/% popover)
- Tax (label with the rate or "Tax (incl.)" when prices include tax)
- **Grand total** (large)

**Coupon**
- One-line input under the cart: type code + Enter → Apply. Shows a green chip `EID10 (-100)` with an `x`, or a red inline reason. Disabled with a hint when offline (unless `allow_coupons_offline`).

**Customer selector**
- Local search-as-you-type on name/phone. Default is "Walk-in customer".
- **"+ New customer"** opens a small modal (name, phone) → saved locally to `outbox_customers`, selected immediately, synced in the background. Works offline.

**Pay modal** (opens on Pay button or `F12`)
- Shows the **final Total** in large text, with a small breakdown (discount, tax).
- Payment rows: one amount input per method (Cash, JazzCash, Easypaisa, Card). **Cash is pre-focused.** JazzCash/others show an optional reference field.
- Quick cash buttons: **Exact**, 500, 1000, 5000.
- Live display recalculated on every keystroke:
  - **Received:** sum of inputs
  - **Change to give back:** `max(received - total, 0)` (green, large)
  - **Balance due:** `max(total - received, 0)` (orange)
- If balance due > 0 and no customer is selected → show "Select a customer to save as partially paid" and disable Confirm (or let them pick the customer inside the modal).
- If change > 0 but it exceeds the cash entered → error ("Change can only be given from cash").
- **Enter** confirms and follows section 8.4. The confirm button is disabled after the first click (no double submit).

**After success**
- Show the **receipt rendered on the device** (`receipt.js`, print-friendly CSS, 80mm thermal width) with "Change: X" prominent, a Print button, and **"New sale"** focused by default. The cart is already empty. The server's `sales#receipt` (for reprints of synced sales) must use the same layout and CSS.

**"This device" sales list:** today's sales from IndexedDB with sync status, reprint receipt, works offline.

**Keyboard shortcuts:** `F2` focus search, `F3` line/order discount, `F4` pick customer, `F8` coupon, `F12` open Pay, `Esc` close modal, `Enter` confirm, `↑/↓` select line, `+`/`-` quantity, `Delete` remove line.

**Design rules:** large touch-friendly buttons, big readable fonts, no confirmation popups except destructive actions, sensible defaults (payment = cash, qty = 1, customer = walk-in).

## 19. Admin screens (online, Turbo)

**Promotions** (`admin/promotions`): index (name, type, scope, target, dates, active toggle), new/edit form with fields that change by type:
- `percent_off` / `amount_off`: value.
- `buy_x_get_y`: buy quantity, free quantity.
- Scope: product, category (ADAPT), or order (min order amount).
- Start/end date-time, priority, stackable, active.
- Show a plain-language preview ("Buy 2 get 1 free on Coca Cola"). Note in the UI that devices pick up changes at their next catalog refresh.

**Coupons** (`admin/coupons`): index (code, type, value, used/limit, expiry, active), form, **"Generate code"** button, optional customer restriction, usage limit, per-customer limit, min order, max discount, dates, and redemption history.

**Devices** (`admin/pos_devices`): code, name (editable), last seen, last sync, **pending count**. Highlight devices with pending sales that have not synced for more than 24 hours.

**Review queue** (`admin/sale_reviews`): sales with `needs_review = true` and no `reviewed_at`, showing the notes (price drift, stock shortfall, invalid coupon, etc.), a link to the sale, and a **Mark reviewed** action (sets `reviewed_by`/`reviewed_at`). Show a count badge in the admin navigation.

## 20. Sales history, cancel, receive payment (online only)

- `sales#index`: filter by date/status/customer/device/needs review, search by invoice number, using `sold_at`. Columns: invoice, sold time, customer, subtotal, discount, tax, total, paid, balance, status, review flag.
- `sales#show`: items with their discounts, payments, coupon used, status, review notes, Reprint receipt, **Receive payment** (if balance due), **Cancel sale**.
- **`Sales::AddPayment` service** (settle a partially paid sale): only for `unpaid`/`partially_paid` sales; in a transaction create `Payment` rows, increase `paid_amount` (cap at total; return change if overpaid in cash), update status (`paid` when balance reaches 0), call `Sales::Accounting.post_payment`. Also reachable from the customer page.
- **`Sales::Cancel` service**, in one transaction: mark `cancelled` (reason, user, time), **add back `remaining_quantity`**, post reversing Plutus entries, **release the coupon** (decrement `used_count`, delete the redemption). Only for non-cancelled, **already synced** sales. Require a reason and confirmation (destructive action). A sale still pending on a device cannot be cancelled from the server; the device outbox screen offers **"Discard unsynced sale"** only with a strong confirmation and a reason (rare, manager use).
- **Receipt:** shop name/address/phone, tax registration no., invoice no, date, cashier, customer, items with quantity/price/line discount, subtotal, discounts (labeled), tax, **total**, paid by method, **change**, balance due.

## 21. Edge cases to handle

**Offline / sync**
- The same sale is uploaded twice (timeout, retry, two tabs, two syncs at once): the `client_uuid` unique index guarantees a single sale, one stock deduction, one accounting entry.
- Internet drops in the middle of a sync request: the sale stays `pending` (or `syncing` reset to `pending` on next app start) and is retried; the server is idempotent.
- App is closed/crashes while sales are pending: on next open, reset stale `syncing` items to `pending` and resume.
- Session expires while offline: keep everything; after re-login, sync continues. Never discard the outbox on logout.
- A different cashier logs into the same device: the outbox is device-level; sales keep their original `cashier_id`.
- Device clock is wrong: `sold_at` uses `clock_offset_ms` from the last bootstrap; warn when skew is large; the server flags large differences.
- Product deleted or deactivated on the server while a device is offline: the sale still imports (use soft-deleted/unscoped lookup); if the product row truly does not exist, `rejected` with a clear error for manual handling. `# ADAPT`
- Price, promotion, or coupon changed while offline: the sale keeps the device's snapshot; the server flags price drift or invalid promotions/coupons for review.
- Stock goes negative after sync: flagged with a review note, corrected by the next stock-in.
- Customer created offline duplicates an existing customer's phone: link to the existing customer and flag.
- Sale references an offline customer that hasn't synced: keep the sale `pending` until the customer syncs.
- Browser storage cleared / new browser profile: new device code; unsynced data on the old profile is lost, so warn users not to clear site data and provide the export button.
- Service worker update during a sale: never reload automatically.
- First run without internet: show "Connect to the internet once to set up this device".

**Sales logic**
- Empty cart: Pay button disabled.
- Double-click on Confirm: disable after the first click; the sale is created only once locally (single IndexedDB transaction).
- Two cashiers using the last coupon redemption: coupon row lock on the server; the second is still recorded but flagged.
- Discount larger than the line/order amount: clamp and warn; total never negative.
- A 100% discount makes the total 0: sale completes as `paid` with no payment rows required.
- Overpayment with non-cash methods is rejected.
- Received = 0 with a customer selected → `unpaid` (credit sale).
- Received < 0 or non-numeric input is rejected.
- Deleted/inactive product still in a cart → drop it and warn.
- Money precision: integer paisa in JS, `BigDecimal` in Ruby; never floats.
- Order-level discount allocation rounding: allocated pieces must sum exactly to the order-level discount.

## 22. Tests (write these)

**JavaScript**
- `pricing.js` golden cases (section 13): line manual discount (percent/amount), order manual discount, `buy_x_get_y` (buy 2 get 1: qty 3 → 1 free, qty 5 → 1 free, qty 6 → 2 free), best-promotion selection and stackable, coupon rules (percent with cap, amount, min order, expired, limits, invalid code does not throw), `coupon_stackable_with_promotions = false`, tax-exclusive and tax-inclusive with mixed rates, clamping (discount ≥ amount → total 0), rounding (totals equal sum of lines, allocation sums exactly).
- `cart.js`: add, increment, decrement (at 1 removes + undo restores), setQty 0 removes, customer, coupon set/remove, persistence to IndexedDB and restore after reload.
- `sync.js` (with a mocked fetch and fake-indexeddb): success marks `synced`; network error keeps `pending` and backs off; `rejected` marks `failed`; 401 pauses without data loss; the mutex prevents overlapping syncs; customer id mapping applied.
- Invoice sequence increments atomically and never repeats.

**Ruby**
- `Pricing::Verify`: accepts golden payloads; rejects wrong tax, wrong total, discount mismatch, negative amounts, `paid_amount > total`.
- `Sales::Import`:
  - happy path: `paid` sale, stock reduced, payments net, `sale_discounts` created, `unit_cost` filled from the server
  - **idempotency:** importing the same `client_uuid` twice creates one sale, deducts stock once, posts Plutus once, returns `duplicate`
  - stock shortfall: sale recorded, `needs_review`, note added
  - price drift beyond tolerance: flagged
  - coupon invalid at sync: recorded, flagged; valid coupon: redemption created and `used_count` incremented
  - partial sale with customer → `partially_paid` with a receivable entry; without a customer → recorded and flagged
  - offline customer mapping (`customer_client_uuid`), phone-matching to an existing customer
  - invoice number conflict with a different uuid → suffixed and flagged
  - arithmetic mismatch → `rejected`, nothing saved
  - Plutus entries balanced in both tax modes and dated by `sold_at`
  - one bad sale in a batch does not block the others
  - concurrent imports of the same uuid (threads) → one sale
- `Sales::AddPayment`, `Sales::Cancel` (stock restored, reversing entries, coupon released).
- Controller tests for `/pos/sync`, `/pos/bootstrap` (delta `since`, deleted ids, no cost fields), `/pos/ping`.

**End-to-end (Playwright or Capybara with a headless Chrome)**
- Load the POS online (catalog downloads) → go offline (`context.setOffline(true)`) → scan, change quantity, apply a discount, pay 200 on a 150 total, see "Change: 50", print receipt → repeat for 3 sales → reload the page while offline (must still load) → go online → all 3 sales upload, no duplicates, stock and Plutus correct, indicator turns green.
- Simulate a flaky connection (slow network, dropped responses) and repeated syncs → no duplicates.

**Manual test script:** DevTools → Application → Service Workers → Offline; Network → Slow 3G; stop the Rails server mid-sync; clear the server cache; expire the session.

## 23. Non-functional requirements

- POS interactions (scan → line appears, quantity change, totals) respond in under ~50 ms with a 10,000-product catalog.
- First catalog download shows progress; later deltas are small.
- No third-party scripts, fonts, or images from external hosts on POS pages.
- Log sync results on the server (device, counts, warnings, errors) and expose the last sync info in the device admin screen.
- Accessibility: large targets, visible focus, readable contrast.

## 24. Build order

**Phase 0: Hotwire (section 4)**
1. Install Turbo + Stimulus, migrate legacy UJS/Turbolinks, pass the Phase 0 checklist. Commit.

**Phase 1: Foundations**
2. Migrations, models, settings, Plutus account seeds.
3. `pricing.js` with golden test cases (start here; everything depends on it) and `Pricing::Verify` in Ruby.

**Phase 2: Offline-capable POS shell**
4. `db.js` (IndexedDB), `/pos/bootstrap` (full + delta), `/pos/ping`, `/pos/session`, `PosDevice` and device codes.
5. Service worker, manifest, precache list, offline fallback page. Verify the POS loads offline.
6. Client cart + POS screen (search, barcode add, cart, quantity `-`/`+`/typed/`N*`, undo), local product search.

**Phase 3: Selling features (all local)**
7. Line discount and whole-sale discount UI.
8. Tax display and settings.
9. Customer selector + local quick-add customer.
10. Coupon field (online validation; offline rules) and the admin coupons screen.
11. Admin promotions screen; promotions in bootstrap and the calculator.
12. Pay modal with live change/balance.
13. Local sale completion (outbox, invoice numbers), device-rendered receipt and print CSS, "New sale" flow, "This device" list.

**Phase 4: Sync and server side**
14. `/pos/sync`, `Customers::Import`, `Sales::Import` (idempotency, stock, coupons, flags), `Sales::Accounting`.
15. `sync.js` (loop, backoff, mutex), connection indicator, outbox screen, export, logout warning.
16. Admin: devices, review queue.

**Phase 5: Back-office and polish**
17. Sales history/show (Turbo), `Sales::AddPayment`, `Sales::Cancel`.
18. Keyboard shortcuts, polish, performance pass.
19. Full test suite including offline end-to-end tests.

## 25. Out of scope for now (do not build yet, but keep the design open to it)

Hold/resume sales, returns against invoices (must later reverse discounts/tax proportionally), shifts and cash drawer reports, loyalty points, gift cards, multi-branch, full roles/permissions (only the `can_override_discount` flag exists), automatic rounding of the total to the nearest rupee, offline cancellation/refunds, real-time push updates from server to devices.
