# Business Dashboard: Step-by-Step Implementation

Build a read-only business dashboard in this Rails 8.1 app (Devise, Bootstrap). The dashboard **is the existing home page**: `root 'home#index'` stays as it is, and `HomeController#index` + `app/views/home/index.html.erb` become the dashboard. Keep any existing `before_action` / authentication on `HomeController`.

Follow the steps **in order**. After each step, make sure the app still boots and `/` loads before moving on.

## Ground rules

- Read-only: do not change existing models' behavior, enums, callbacks or columns.
- All numbers come from SQL aggregates (`sum`, `count`, `group`, `pluck`). No looping over records, no N+1.
- Always exclude cancelled sales. Sale status enum is `{ unpaid: 0, partially_paid: 1, paid: 2, cancelled: 3 }`. Add `scope :not_cancelled, -> { where.not(status: :cancelled) }` to `Sale` if it doesn't exist.
- Partner types are `customer` and `supplier` (`BusinessPartner.partner_type` enum).
- Sales are filtered by `sales.sold_at` (not `created_at`). Use `Time.zone` for all ranges.
- `expenses.amount` and `vouchers.amount` are **float**: call `.to_d` before arithmetic. Do not change the column types.
- Guard every division against zero.
- Reuse the app's existing money-format helper. If there is none, add `money(amount)` to `DashboardHelper` using `number_to_currency`.
- Group by day/hour using SQL that matches the DB adapter in `config/database.yml` (SQLite: `strftime`; PostgreSQL: `date_trunc` / `EXTRACT`), or `pluck` small results and group in Ruby. Do not add `groupdate`.
- UI is Bootstrap only (`card`, `row/col-*`, `table table-sm`, `badge`, `table-responsive`). Mobile = single column. Every chart/table needs an empty state ("No data for this period").

---

## Step 1: Add Chartkick and Chart.js

1. Add `gem "chartkick"` to the Gemfile and run `bundle install`.
2. Set up Chart.js using the app's current JS setup:
   - importmap: `pin "chartkick", to: "chartkick.js"` and `pin "Chart.bundle", to: "Chart.bundle.js"`, then `import "chartkick"` and `import "Chart.bundle"` in `application.js`.
   - jsbundling/esbuild: `yarn add chartkick chart.js` and import both in `application.js`.
3. Make sure Turbo (if present) does not break charts: import Chartkick in the main JS entry point.

**Done when:** a throwaway `<%= line_chart({ "a" => 1, "b" => 2 }) %>` renders on `/`. Remove it afterwards.

## Step 2: Add indexes (one migration)

Create `db/migrate/XXXX_add_dashboard_indexes.rb` using `add_index ..., if_not_exists: true`:

- `expenses(date_at)`
- `payments(created_at)`
- `inventories(expiry_date)`
- `coupons(expires_at)`

Run `bin/rails db:migrate`. Change nothing else in the schema.

**Done when:** migration runs cleanly.

## Step 3: Period object and helpers

1. Create `app/services/dashboard/period.rb` (PORO):
   - Input: `params[:range]` (`today | 7d | 30d | this_month | last_month | this_year | custom`), plus `params[:from]`/`params[:to]` (YYYY-MM-DD) for custom. **Default: `this_month`.**
   - Methods: `range` (current, a `Time.zone` time range from beginning of the first day to end of the last day), `previous_range` (same length immediately before), `label`, `cache_key`, `grouping` (`:day` when ≤ 62 days, else `:month`).
2. Create `app/helpers/dashboard_helper.rb`:
   - `money(amount)`, `delta_badge(current, previous)` (▲ green / ▼ red percent; "-" when previous is 0), `pct(part, whole)` (safe division).
3. Add `Sale.not_cancelled` scope if missing.

**Done when:** `Dashboard::Period.new(params)` returns correct ranges in the Rails console for each option.

## Step 4: Controller and page skeleton

1. `HomeController#index`:
   ```ruby
   def index
     @period = Dashboard::Period.new(params)
   end
   ```
   Later steps add service calls here. Keep the controller thin.
2. Replace `app/views/home/index.html.erb` with a `container-fluid` page:
   - Header row: title "Dashboard" + period filter partial.
   - Section placeholders (empty `<div>`s with ids) for: KPIs, trends, products & categories, busiest times, alerts, money owed, production, discounts & warehouses.
3. `app/views/home/_period_filter.html.erb`: Bootstrap button group (Today, 7 days, 30 days, This month, Last month, This year) + a small custom form (from/to date inputs). Highlight the active option. Selecting an option reloads `/` with the params.

**Done when:** `/` shows the header and filter, and changing the period updates the URL.

## Step 5: KPI cards

1. Create `app/services/dashboard/kpis.rb`: `initialize(period)`, `call` returns current and previous values for each KPI. Wrap in `Rails.cache.fetch(["dashboard","kpis",period.cache_key], expires_in: 60.seconds)`.
2. KPI definitions:
   - **Sales**: `SUM(sales.total)`, `sold_at` in range, not cancelled.
   - **Orders**: `COUNT` of those sales; subtext = average basket (sales / orders).
   - **Gross profit**: `SUM(sale_items.profit)` joined to those sales; subtext = margin % of sales.
   - **Expenses**: `SUM(expenses.amount)` where `date_at` in range (cast float → decimal).
   - **Net profit**: gross profit − expenses.
   - **Cash collected**: `SUM(payments.amount)` where `payments.created_at` in range, joined to non-cancelled sales.
   - **Receivable** (as of today, ignores period): `SUM(sales.total - sales.paid_amount)` over sales with status `unpaid` or `partially_paid`.
   - **Payable** (as of today): for `partner_transactions` of supplier partners, `SUM(credit) - SUM(debit)`. Label it "Owed to suppliers".
   - **Stock value** (as of today): `SUM(inventories.remaining_quantity * inventories.unit_purchase_cost)` where `remaining_quantity > 0`.
3. Create `app/views/home/_kpi_card.html.erb` (locals: `title`, `value`, `previous`, `subtext`, `period_based`). Show `delta_badge` only for period-based KPIs; label receivable/payable/stock "as of today".
4. Render as 2 rows of cards: `row row-cols-1 row-cols-md-2 row-cols-xl-4 g-3`.

**Done when:** all nine cards show correct numbers for the selected period.

## Step 6: Trend charts

Create `app/services/dashboard/sales_trend.rb` and render in the "trends" section:

1. **Sales & profit over time** (full width, `col-lg-8`): `line_chart` with two series (Sales, Profit). Group by `period.grouping` (day or month). Fill missing buckets with 0.
2. **Payment method mix** (`col-lg-4`): `pie_chart` (donut) from `payments.payment_method`, `SUM(amount)`, non-cancelled sales, selected period.
3. **Profit vs expenses by month** (full width): `column_chart` with two series for the last 12 months (profit from `sale_items.profit` via non-cancelled sales; expenses from `expenses`).

**Done when:** three charts render and respond to the period filter (chart 3 is always the last 12 months).

## Step 7: Products, categories and busiest times

Create `app/services/dashboard/top_products.rb` and `app/services/dashboard/breakdowns.rb`:

1. **Top 10 products** (`col-lg-6`): table with two Bootstrap tabs: "By revenue" (`SUM(sale_items.line_total)`) and "By profit" (`SUM(sale_items.profit)`), plus quantity sold. Path: `sale_items.product_id → inventories.item_id → items`. Note `sale_items.product_id` references `inventories`, not `items`. Group by `items.id`; restrict to non-cancelled sales in range.
2. **Sales by category** (`col-lg-6`): `bar_chart`. Path: `sale_items → inventories → items → categories`. Use a LEFT JOIN and label null as "Uncategorized".
3. **Busiest times** (`col-lg-8`): weekday × hour heatmap rendered as a Bootstrap table with background shading based on the sale count (`sales.sold_at`, in range). Use a light scoped CSS rule for the shading; no extra library.
4. **Sales by cashier** (`col-lg-4`): `bar_chart`, `sales.user_id → users.email`.
5. **Sales by POS device**: `bar_chart` from `sales.pos_device_id → pos_devices.name`. Hide it when there is one device or none.

**Done when:** all five blocks render with real data.

## Step 8: Stock alerts

Create `app/services/dashboard/stock_alerts.rb`. Render a row of alert cards (each with a count badge and a "top 5" list; empty state: green "All good"):

1. **Low stock**: items whose summed `inventories.remaining_quantity` ≤ their `reorder_level` (use the inventory row's `reorder_level`; if multiple rows per item, compare the sum to the maximum `reorder_level`). Show item, current qty, reorder level, suggested `reorder_quantity`.
2. **Expiring soon**: inventories with `expiry_date` between today and today + 30 days and `remaining_quantity > 0`. Also show a red count of **already expired** batches with stock left.
3. **Dead stock**: items with stock > 0 and **no `sale_items` in the last 60 days** (through `inventories.item_id`). Show quantity and stock value tied up.

**Done when:** the three alert cards display counts and top-5 lists.

## Step 9: Operations alerts

Create `app/services/dashboard/operations.rb`. Add to the same alerts row:

1. **Needs review**: `COUNT(sales WHERE needs_review = true)`.
2. **Cancellations**: count of cancelled sales in the selected period (`cancelled_at` in range) and the top 3 `cancel_reason` values.
3. **POS sync health**: `pos_devices` where `last_sync_at` is older than 24 hours or null, or `pending_count > 0`. Show name, last seen, last sync, pending count. Green "All devices healthy" if none.
4. **Pending transfers**: count of `inventory_transfers` with `status = 0` (default/pending) and the last 5 (reference, source → destination warehouse, quantity, date).

**Done when:** four more alert cards render.

## Step 10: Money owed

Create `app/services/dashboard/receivables.rb` and render a "Money owed" section:

1. **Top 5 customers owing**: sales with status `unpaid`/`partially_paid`, grouped by `business_partner_id`, `SUM(total - paid_amount)`; show partner name and amount. Include a "Walk-in / no customer" row when `business_partner_id` is null.
2. **Customers over credit limit**: customers whose outstanding amount (same calculation) is greater than `business_partners.credit_limit`. Skip partners where `credit_limit` is null or 0. Show name, balance, limit, and the amount over.
3. **Top 5 suppliers we owe**: from `partner_transactions` for supplier partners, `SUM(credit) - SUM(debit)` per partner, only those > 0.

**Done when:** the section shows three tables with correct data.

## Step 11: Production (hide whole section if there are no production runs)

Create `app/services/dashboard/production.rb`:

1. **Last 10 runs** table: date, reference, input items (via `production_run_inputs → inventories → items`), consumed quantities, total produced (`SUM(production_run_outputs.quantity_produced)`), **actual yield %** (produced / consumed), **expected %** (input-weighted sum of main-product and byproduct `production_yield_rules.expected_ratio`; waste is tracked per input), and the difference (red text when actual < expected).
2. **Yield trend**: `line_chart` of actual yield % over the last 30 runs.
3. **Cards**: average yield % in the selected period, and total `SUM(production_run_outputs.allocated_cost)` in the selected period (by `production_runs.production_date`).

**Done when:** the production section renders with correct yield numbers, and disappears when there are no runs.

## Step 12: Discounts, promotions and warehouses

Create `app/services/dashboard/discounts.rb` and a warehouse query in `stock_alerts.rb`:

1. **Discounts** (`col-lg-6`): total `SUM(sales.discount)` in the period (non-cancelled) and as % of gross sales (`subtotal`); `bar_chart` of `sale_discounts.amount` grouped by `kind`.
2. **Coupons**: redemptions count and `SUM(coupon_redemptions.amount)` in the period; list active coupons (`active = true`) expiring within 14 days (`expires_at`).
3. **Warehouses** (`col-lg-6`): `bar_chart` of stock value per warehouse (`remaining_quantity * unit_purchase_cost` grouped by `warehouse_id` → `warehouses.name`).

**Done when:** both blocks render.

## Step 13: Performance and polish

1. Make sure every service is wrapped in `Rails.cache.fetch([... , period.cache_key], expires_in: 60.seconds)`.
2. Use `includes`/`joins` appropriately and check the Rails log: each section should run a small, fixed number of queries, with no per-row queries.
3. If Turbo is installed, load the heavy sections (busiest times, dead stock, production) as lazy `<turbo-frame loading="lazy" src="...">` with their own `home` actions/routes; otherwise leave them inline.
4. Responsive check: all grids collapse to a single column on mobile; tables use `table-responsive`.
5. Add empty states everywhere and make money formatting consistent.

**Done when:** `/` loads in under about a second on typical data, and every section shows an empty state instead of an error on a blank database.

---

## Out of scope

No changes to existing columns/types, no `expense_category` column, no accounting (Plutus) reports, no exports/emails/scheduled jobs, no real-time updates, no tests.

## When finished

Reply with: the files created/changed, and any card you had to skip or approximate and why.
