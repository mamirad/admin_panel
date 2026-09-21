# Software Requirements Specification (SRS)
## Oil Extraction Mill Management System (Offline-First Web App with Barcode Support)

**Version:** 1.2
**Date:** 2026-09-14
**Prepared for:** Oil Extraction Mill Owner / Rails Developer
**Status:** Draft — for development in VS Code

---

## 1. Introduction

### 1.1 Purpose
This document specifies the functional and non-functional requirements for a management system for an oil extraction mill business. The system must work fully offline at the mill (where internet may be unreliable), then automatically sync all data to a central/remote database once connectivity returns.

### 1.2 Scope
The system covers the full operational and financial cycle of the mill:
- Buying raw seeds from suppliers/farmers
- Converting raw seeds into oil (and byproducts) via a production/extraction process
- Managing bagged byproducts such as **Wanda** and **Chokar** (bran) as sellable inventory items
- Selling oil, raw seeds, and/or bagged byproducts to customers, using a **barcode scanner and barcode-enabled weighing scale**, or manual entry
- Lending products on credit and collecting payment later
- Giving discounts
- Managing multiple financial accounts (cash, bank accounts)
- Maintaining customer ledgers (running balances)
- Tracking 5 investors' capital, profit share, and withdrawals
- Working offline with local storage, syncing to a remote DB when online

### 1.3 Definitions
| Term | Meaning |
|---|---|
| Raw Seed | Unprocessed input material (e.g., cottonseed, mustard, sunflower seed) |
| Extraction Batch | A production run converting a quantity of raw seed into oil + byproduct (oil cake/khal) |
| Byproduct | Residue from extraction (oil cake), often sellable separately |
| Ledger | Running account of debits/credits per customer, supplier, investor, or internal account |
| Sync Engine | Background process that pushes/pulls data between local device and central server |
| Node/Device | A physical computer/tablet running the local (offline-capable) app at the mill |

---

## 2. Overall Description

### 2.1 Business Overview
The mill:
1. Purchases raw seeds from suppliers (cash or credit).
2. Extracts oil from seeds in production batches, producing oil + byproducts (oil cake, **Wanda**, **Chokar**), typically packed and sold in **bags**.
3. Sells oil, leftover raw seeds, and bagged byproducts to customers (cash, credit/lending, or partial + discount) — items can be added to a sale by **scanning a barcode** (including barcodes printed by a barcode-enabled weighing scale) or by **manual entry**.
4. Tracks money across multiple accounts (cash drawer, bank account #1, bank account #2, mobile wallet, etc.).
5. Reports periodically to 5 investors on capital, expenses, revenue, and profit share.

### 2.1.1 Hardware Already Available
| Device | Use |
|---|---|
| Barcode-enabled weighing scale | Weighs a bag/item and prints a barcode label encoding item + weight (and/or price) |
| Barcode scanner | Reads barcodes (from the scale's printed labels, or pre-printed item barcodes) during sale entry |

Both devices should be supported as **input accelerators only** — every field they fill must remain manually editable, since not everything is barcoded (e.g., loose raw seed sales) and scanners/scales can occasionally misread.

### 2.2 User Roles
| Role | Description |
|---|---|
| Owner/Admin | Full access: accounts, investors, reports, settings, user management |
| Manager/Operator | Day-to-day: purchases, production, sales, payments, ledger entries |
| Accountant | Accounts, payments, ledger, reports (no user management) |
| Investor (optional, read-only) | View their own capital/profit reports only (via periodic export or a limited portal) |

### 2.3 Operating Environment
- **Primary use site:** the mill (often weak/no internet)
- **Devices:** one or more desktop/laptop computers at the mill, possibly a tablet
- **Central system:** cloud-hosted (or office server) database, reachable when internet is available
- **Multiple mill locations (future):** design should not block adding branches later

---

## 3. System Architecture Overview

### 3.1 High-Level Architecture
```
┌─────────────────────────────┐        sync (HTTPS/JSON)        ┌───────────────────────────┐
│   LOCAL RUBY NATIVE APP      │ <──────────────────────────────> │   CENTRAL RAILS API + DB   │
│   (runs at the mill)         │        when internet available   │   (cloud/office server)    │
│                               │                                  │                             │
│  - Local SQLite DB            │                                  │  - PostgreSQL               │
│  - Full offline CRUD          │                                  │  - Multi-device / multi-mill│
│  - Background Sync Worker     │                                  │  - Reporting / Investor view│
│  - Native window (webview)    │                                  │  - Backups                  │
└─────────────────────────────┘                                  └───────────────────────────┘
```

### 3.2 Web-Based Offline-First Approach (Current Focus)
**Native app is deferred/out of scope for now.** The system will be built as a **Progressive Web App (PWA)** backed by a Rails API, so it runs in a normal browser (desktop, and tablet if needed) but keeps working with no internet.

**Recommended stack:**
- **Backend:** Ruby on Rails API + PostgreSQL — the single source of truth ("central/remote DB").
- **Frontend:** Plain **Rails ERB views + vanilla JavaScript + plain CSS** — no frontend framework (no Turbo/Stimulus/Vue/React). Structured as a **PWA**:
  - A hand-written **Service Worker** (`app/javascript` or `public/service-worker.js`) caches the app shell (HTML/CSS/JS assets) so the pages themselves load with no internet.
  - **IndexedDB**, used directly via its native browser API (a small hand-rolled wrapper module is fine — no need for Dexie.js if you'd rather keep dependencies minimal) stores actual business data locally — purchases, sales, ledgers, inventory — so data entry works fully offline.
  - Plain JS modules (`sync.js`, `db.js`, `barcode.js`, etc.) loaded via `<script>` tags or Rails asset pipeline/importmap — no build step required if using importmap-rails.
  - A **Sync Manager** written in plain JS detects connectivity (`navigator.onLine` + a periodic `fetch` ping) and pushes/pulls data to/from the Rails API (`fetch()` calls, JSON) when online.
- **"Installable" experience:** With a plain PWA manifest (`manifest.json`) and the service worker, staff can "Add to Home Screen" / "Install App" on desktop Chrome/Edge — no framework needed for this.
- **Barcode hardware:** Both the barcode scanner and the barcode-enabled scale connect as **standard input devices** (scanner acts as a keyboard-wedge; scale prints a barcode that is then scanned) — the page just listens for fast sequential keystrokes into a focused input field with a plain JS event listener (no library needed).

**Why this fits the requirement:**
- Reuses 100% of your Rails skills; ERB views keep everything in one familiar codebase with no separate frontend build/toolchain to maintain.
- No app packaging/installer pipeline to maintain right now.
- Still gives an offline-capable, app-like experience via PWA + IndexedDB + Service Worker, using only browser-native JS APIs.
- A true native wrapper (via `webview` gem, Tauri, etc.) can be added **later** as a thin shell around this same web app, with minimal rework, if you revisit that requirement.

### 3.3 Offline-First Data Strategy
- Every table has: `uuid` (primary key, generated client-side in the browser), `created_at`, `updated_at`, `deleted_at` (soft delete), `synced_at`, `device_id`, `sync_version`.
- All local writes go to **IndexedDB (in-browser)** first — **the UI never waits on the network**.
- A `sync_queue` object store records every create/update/delete as an event to be pushed.
- Sync worker runs every N seconds/minutes when online:
  1. **Push:** send unsynced local events to server in order.
  2. **Pull:** fetch server events newer than last known `synced_at` checkpoint.
  3. **Apply:** merge pulled changes into local DB.
- **Conflict resolution:**
  - Default: **last-write-wins** based on `updated_at`, for non-financial fields (names, notes, phone numbers, etc.).
  - **Financial records (payments, ledger entries, sales, purchases) are never overwritten** — they are treated as **append-only/immutable events**. If two devices create conflicting entries, both are kept and a "reconciliation" flag/report surfaces them for the owner to review. This avoids silently losing money records.
  - Ledger/account **balances are always derived (calculated), never stored/synced directly** — this avoids balance conflicts entirely (see Section 5.6).

### 3.4 Technology Stack Summary
| Layer | Technology |
|---|---|
| Frontend (browser) | Rails ERB views + plain HTML/CSS + vanilla JavaScript (no frontend framework) |
| Asset delivery | Rails asset pipeline / importmap-rails (no JS build step required) |
| Offline local storage | Native browser **IndexedDB** API (small hand-rolled wrapper, no external DB library required) |
| Service Worker | Hand-written `service-worker.js` — caches app shell + assets for offline load |
| Central server | Ruby on Rails API + PostgreSQL |
| Sync transport | HTTPS + JSON via native `fetch()` (custom `/api/sync/push` and `/api/sync/pull` endpoints) |
| Background jobs (server) | Sidekiq (report generation, notifications) |
| Barcode input | Scanner as HID keyboard-wedge (no driver); scale prints barcode labels that are scanned like any other item; read via plain JS `keydown` listener |
| Auth | Devise / JWT on the server; session persisted locally for offline login |
| Reports/PDF export | Prawn or `wicked_pdf` |
| Charts (dashboard) | Chart.js loaded directly via `<script>` tag (no wrapper library) |

---

## 4. Functional Requirements

### 4.1 Raw Seed Purchase Module
- **FR-1.1:** Record purchase of raw seeds: supplier, seed type, quantity (kg/mound/ton), rate per unit, total amount, date, payment status (paid/partial/credit).
- **FR-1.2:** Support partial payment at time of purchase; remaining amount goes to supplier's payable ledger.
- **FR-1.3:** Deduct paid amount from the selected account (cash/bank).
- **FR-1.4:** Auto-increase raw seed inventory (by seed type) on purchase confirmation.
- **FR-1.5:** Support purchase returns (defective/short-weight seed) with inventory and ledger reversal.
- **FR-1.6:** Attach optional notes/photo (e.g., weighbridge slip) to a purchase record.

### 4.2 Oil Extraction / Production Module
- **FR-2.1:** Create a "Production Batch": select seed type + quantity consumed from inventory, extraction date, machine/shift (optional).
- **FR-2.2:** Record outputs of the batch: oil quantity produced, and byproduct quantities produced — **Oil Cake, Wanda, Chokar** (or any other configurable byproduct type), plus wastage %.
- **FR-2.2a:** Byproducts that are packed into bags (e.g., Wanda, Chokar) must record **number of bags** and **weight per bag** (and/or total weight) so both bag-count and weight-based selling are supported later.
- **FR-2.2b:** Each packed bag can optionally have a **barcode label generated** (via the barcode-enabled scale or a label printer) at the time of packing, linking that physical bag to its batch/product/weight for later scanning at sale time.
- **FR-2.3:** Auto-deduct consumed raw seed from inventory; auto-increase oil inventory and each byproduct's inventory (by bag count and/or weight, depending on the item's unit type).
- **FR-2.4:** Calculate extraction yield % (oil output / seed input) per batch, per seed type, over time — for efficiency tracking.
- **FR-2.5:** Track production cost per batch (labor, electricity, machine cost — optional/future) to compute per-liter/per-kg cost of oil.
- **FR-2.6:** Batch traceability: given a sale of oil, be able to trace back which purchase batch(es) the seed came from (FIFO costing recommended).

### 4.3 Sales Module (Oil, Raw Seeds, Wanda, Chokar & Other Byproducts)
- **FR-3.1:** Record sale of oil, raw seed, and/or any byproduct (Oil Cake, Wanda, Chokar, etc.) to a customer: item, quantity, rate, discount, total, date.
- **FR-3.2:** Support mixed invoices (multiple items in one sale, e.g., oil + a few bags of Chokar in the same invoice).
- **FR-3.3:** Support full payment, partial payment, or full credit (lending) at time of sale.
- **FR-3.4:** Deduct sold quantity from relevant inventory automatically.
- **FR-3.5:** Generate a printable/exportable invoice/receipt (PDF).
- **FR-3.6:** Support sales returns with inventory and ledger reversal.

**Barcode & Manual Entry (both supported side by side):**
- **FR-3.7:** The sale screen must offer **two equivalent ways to add a line item**:
  1. **Scan mode:** focus stays on a "scan" input; scanning a barcode (from a pre-labeled bag, or a bag freshly weighed and labeled by the barcode scale) auto-looks-up the item and, if the barcode encodes a weight/price (as most scale-printed barcodes do), auto-fills quantity and/or rate.
  2. **Manual mode:** a normal "Add Item" search/select flow where staff picks the item and types in quantity/rate by hand — used for loose raw seed sales or when a barcode isn't available/misreads.
- **FR-3.8:** Every auto-filled field from a scan (item, quantity, rate) **remains editable** before the line is added to the invoice — scanning pre-fills, it never locks the field.
- **FR-3.9:** If a scanned barcode doesn't match any known item, show a clear "Unknown barcode" message and let staff fall back to manual entry immediately (no dead end).
- **FR-3.10:** Support a "quick scan" flow for repeat/bulk bag sales (e.g., selling 20 bags of Chokar): scan each bag in sequence, each becomes its own line item or is auto-grouped into a quantity, staff's choice via a toggle.
- **FR-3.11:** Barcode format should be documented/configurable (e.g., `ITEMCODE-WEIGHT-BATCHID` or whatever the scale outputs) so the parser can be adapted to the specific scale model in use.

### 4.4 Credit Sales ("Lending") & Receivables
- **FR-4.1:** When a sale is fully or partially unpaid, create a **receivable entry** against that customer.
- **FR-4.2:** Support recording a **payment received later** against one or more outstanding invoices (partial or full settlement).
- **FR-4.3:** Track **due dates** (optional) and flag overdue customer balances.
- **FR-4.4:** Provide an "Outstanding Receivables" report: per customer, total owed, oldest unpaid invoice, aging (0–30/31–60/60+ days).
- **FR-4.5:** Support sending a reminder (SMS/WhatsApp link or printed statement) — optional/future.

### 4.5 Discount Management
- **FR-5.1:** Allow a discount per invoice line item and/or per whole invoice (flat amount or %).
- **FR-5.2:** Discounts should be recorded explicitly (not just a lower price) so reporting can show "gross sales vs. discounts given vs. net sales."
- **FR-5.3:** Optional: discount approval rules (e.g., manager-only for discounts above X%) — future enhancement.
- **FR-5.4:** Report: total discounts given, by customer, by period, by staff member who approved it.

### 4.6 Accounts & Finance Module
- **FR-6.1:** Support multiple financial accounts: Cash-in-hand, Bank Account 1, Bank Account 2, Mobile Wallet, etc. (user-configurable list).
- **FR-6.2:** Every money-in or money-out transaction must specify **which account** it affects (e.g., "customer paid ₨50,000 into Bank Account 1", "paid supplier ₨20,000 from Cash").
- **FR-6.3:** Support account-to-account transfers (e.g., cash deposited into bank).
- **FR-6.4:** Every account has a running balance **derived from its transaction history** (never manually edited directly — corrections happen via an explicit "adjustment" transaction type, for audit trail).
- **FR-6.5:** Daily cash/bank position report: opening balance, total in, total out, closing balance, per account.
- **FR-6.6:** Support recording general business expenses (electricity, salaries, transport, maintenance) against an account, categorized by expense type.

### 4.7 Customer Ledger
- **FR-7.1:** Each customer has a ledger: chronological list of all invoices (debit), payments received (credit), discounts, and returns — with a running balance.
- **FR-7.2:** Ledger must be filterable by date range and exportable/printable (statement of account).
- **FR-7.3:** Same ledger concept applies to **suppliers** (payable ledger — what the mill owes them).
- **FR-7.4:** Opening balances must be supported (for migrating existing customers/suppliers with prior balances into the new system).

### 4.8 Investor Management
- **FR-8.1:** Maintain a record for each of the 5 investors: name, contact.
- **FR-8.1a:** Investor **profit-share % is NOT fixed** — it can change over time and/or per project/period. The system must maintain a **history of share agreements** per investor: `percent`, `effective_from` date, `effective_to` date (or open-ended), and an optional `project`/`period` label — so historical P&L splits always use the percentage that was active *at that time*, even if it's changed since.
- **FR-8.2:** Track each investor's **capital contributions** (money invested into the business) and **withdrawals/profit distributions** — each investor has their own capital account/ledger, similar to the customer ledger.
- **FR-8.3:** Periodic **Profit & Loss report** (e.g., monthly/quarterly, or per project): total revenue − total cost (raw material + expenses) = net profit, then auto-calculate each investor's share using **whichever share % was in effect during that reporting period** (per FR-8.1a). If the share % changed mid-period, prorate by date or split the report into sub-periods — configurable.
- **FR-8.4:** Investor statement: capital in, share of profit (by period/project, showing which % applied), withdrawals, current capital balance — printable/exportable per investor.
- **FR-8.5:** When adding/changing an investor's share %, the change must be entered with an effective date **before** it applies — never silently edited on the current record — to preserve historical accuracy.
- **FR-8.6 (optional/future):** Read-only investor login/portal to view their own statement without seeing full business data.

### 4.9 Inventory Module (supports 4.1–4.3)
- **FR-9.1:** Track stock levels for: each raw seed type, extracted oil, and each byproduct type — **Oil Cake, Wanda, Chokar**, and any future item — configurable as a product list rather than hard-coded.
- **FR-9.1a:** Each product has a **unit type**: weight-based (kg), volume-based (liters, for oil), or **bag-based** (count of bags with a standard weight per bag). **Wanda and Chokar must support BOTH modes** — sold as standard fixed-weight bags most of the time, but also sellable as **loose weight** (kg) when needed. This should be a per-sale-line choice, not a fixed setting per product.
- **FR-9.1b:** Each product can optionally carry a **barcode/SKU** used for scanning at sale (and optionally at packing/production time).
- **FR-9.2:** Low-stock alerts (configurable threshold), per item.
- **FR-9.3:** Stock valuation report (quantity × average/FIFO cost), per item.
- **FR-9.4:** Stock ledger per item: every in/out movement with reference to the source transaction (purchase, production, sale, return, adjustment).

### 4.10 Sync & Offline Module
- **FR-10.1:** All modules above must work fully with no internet connection.
- **FR-10.2:** Visible sync status indicator (e.g., "Offline — 12 records pending sync" / "Synced ✓ 2 mins ago").
- **FR-10.3:** Automatic background sync attempt when connectivity is detected; manual "Sync Now" button also available.
- **FR-10.4:** Conflict/exception log viewable by Admin (see Section 3.3).
- **FR-10.5:** Support multiple devices at the same mill syncing to the same central DB without duplicate records (idempotent sync using UUIDs).

### 4.11 Dashboard Module
A single "home screen" giving the owner/manager an at-a-glance view of the business, on login. Should update live when online and show the last-known snapshot when offline (clearly labeled "as of [time], offline").

**Top summary cards (today, with comparison to yesterday/this-week-so-far):**
- **FR-11d.1:** Total sales today (amount + count of invoices), split by cash/credit.
- **FR-11d.2:** Total purchases today (amount + qty of seed bought).
- **FR-11d.3:** Total collections received today (payments against receivables).
- **FR-11d.4:** Total expenses today.
- **FR-11d.5:** Combined cash + bank balance (all accounts), with a breakdown per account on hover/click.
- **FR-11d.6:** Total outstanding receivables (money customers owe) and total payables (money owed to suppliers) — net position at a glance.

**Operational widgets:**
- **FR-11d.7:** Current stock levels for oil, raw seeds, Wanda, Chokar, and other byproducts — with low-stock items highlighted.
- **FR-11d.8:** Today's production summary: batches run, seed consumed, oil + byproduct yield, extraction yield %.
- **FR-11d.9:** Recent activity feed (last N purchases/sales/payments across the system).
- **FR-11d.10:** Sync status widget: online/offline indicator, last successful sync time, count of records pending sync.

**Trend charts (configurable range: 7/30/90 days):**
- **FR-11d.11:** Sales trend line chart (daily totals).
- **FR-11d.12:** Purchase vs. Sales comparison chart.
- **FR-11d.13:** Profit trend chart (revenue − cost, by day/week/month).
- **FR-11d.14:** Top customers by sales volume / top suppliers by purchase volume (small leaderboard widgets).

**Admin-only widgets:**
- **FR-11d.15:** Investor capital & profit-share summary (5 investors, current capital balance, share of latest period's profit).
- **FR-11d.16:** Aging summary for receivables (0–30/31–60/60+ days) as a mini chart.

**Behavior:**
- **FR-11d.17:** Dashboard must be usable offline, computed from local IndexedDB data, and refresh automatically after each sync.
- **FR-11d.18:** Dashboard should be the default landing page after login, with quick-action buttons (New Purchase, New Sale, New Payment, New Production Batch) for fast access to the most common tasks.

### 4.12 Reporting Module
- **FR-11.1:** Daily summary report (purchases, sales, production, cash position).
- **FR-11.2:** Profit & Loss statement (configurable date range).
- **FR-11.3:** Customer aging/receivables report.
- **FR-11.4:** Supplier payables report.
- **FR-11.5:** Investor capital/profit-share report.
- **FR-11.6:** Inventory valuation & movement report.
- **FR-11.7:** Extraction yield/efficiency report.
- All reports exportable as PDF and/or CSV.

### 4.13 User & Access Management
- **FR-12.1:** Role-based login (Owner/Admin, Manager, Accountant).
- **FR-12.2:** Local login (PIN/password) works offline; syncs to central user directory when online.
- **FR-12.3:** Audit trail: who created/edited/deleted each record and when.

---

## 5. Data Model (Core Entities)

```
Account            (id/uuid, name, type[cash/bank/wallet], opening_balance, is_active)
Supplier           (id/uuid, name, phone, address, opening_balance)
Customer           (id/uuid, name, phone, address, opening_balance)
Investor           (id/uuid, name, phone)
InvestorShareAgreement (id/uuid, investor_id, percent, effective_from, effective_to, project_or_period_label, notes)
SeedType           (id/uuid, name, unit[kg])
Product            (id/uuid, name, type[oil/oil_cake/wanda/chokar/other],
                     unit_type[weight/volume/bag], supports_loose_and_bag[boolean],
                     barcode/sku, default_bag_weight)

Purchase           (id/uuid, supplier_id, date, status)
PurchaseItem       (id/uuid, purchase_id, seed_type_id, qty, rate, amount)

ProductionBatch    (id/uuid, date, notes)
BatchInput         (id/uuid, batch_id, seed_type_id, qty_consumed, source_purchase_item_id)
BatchOutput        (id/uuid, batch_id, product_id, qty_produced, bag_count, weight_per_bag, barcode_batch_ref)

Sale               (id/uuid, customer_id, date, status, discount_total)
SaleItem           (id/uuid, sale_id, product_or_seed_ref, qty, sale_mode[bag/loose], rate, discount, amount,
                     entry_method[scanned/manual], scanned_barcode)

Payment            (id/uuid, party_type[customer/supplier/investor], party_id,
                     account_id, direction[in/out], amount, date, reference[sale_id/purchase_id/null], notes)

Expense            (id/uuid, account_id, category, amount, date, notes)

AccountTransfer    (id/uuid, from_account_id, to_account_id, amount, date)

InvestorTransaction (id/uuid, investor_id, type[capital_in/withdrawal/profit_share], amount, date)

InventoryMovement  (id/uuid, item_type[seed/oil/byproduct], item_id, qty_change,
                     source_type[purchase/production/sale/return/adjustment], source_id, date)

SyncLog            (id/uuid, table_name, record_uuid, action, device_id, synced_at)
```

**Key design principle:** Account balances, customer balances, supplier balances, and inventory levels are **never stored as a mutable number** — they are always **calculated by summing the relevant transaction/movement tables**. This is what makes offline sync safe: two devices can each add new transactions independently, and when merged, the calculated balance is simply correct — there's no "whose number wins" conflict.

---

## 6. Non-Functional Requirements

| # | Requirement |
|---|---|
| NFR-1 | System must be fully usable with zero internet connectivity at the mill. |
| NFR-2 | Sync must complete without user intervention when internet returns (with manual override available). |
| NFR-3 | No data loss on power/browser crash — IndexedDB writes should be wrapped in transactions. |
| NFR-4 | App shell (via Service Worker cache) must load in under ~3 seconds on typical mill office hardware, even offline. |
| NFR-5 | All financial records are append-only/auditable — no silent hard deletes (use soft delete + audit log). |
| NFR-6 | Regular automatic export/backup of local browser data and server-side DB backups (e.g., nightly Postgres dump). |
| NFR-7 | Data encrypted in transit (HTTPS) during sync; server-side DB access restricted and backed up securely. |
| NFR-8 | System should support at least 3–5 concurrent devices/browsers at one mill site without conflict. |
| NFR-9 | UI should support Urdu/English as needed (optional, based on staff literacy) — plan i18n from the start if likely. |
| NFR-10 | Central server should be able to onboard additional mill branches in the future without redesign. |
| NFR-11 | Barcode scanning must work with a simple USB/Bluetooth HID scanner (types into a focused field) — no special browser permissions or native drivers required. |
| NFR-12 | The app should be installable as a PWA (desktop "Add to Home Screen"/"Install") for an app-like experience without building a separate native binary. |

---

## 7. Suggested Development Phases

1. **Phase 1 — Core Rails App (online-only first, to validate business logic)**
   Accounts, Suppliers, Customers, Purchases, Production (incl. Wanda/Chokar/byproducts), Sales, Payments, Ledgers, Inventory.
2. **Phase 2 — Barcode Support**
   Barcode scan input on the sales screen (scan + manual side by side), barcode/SKU on products, barcode label handling for packed bags.
3. **Phase 3 — Dashboard**
   Summary cards, stock widgets, trend charts, sync status, quick actions.
4. **Phase 4 — Reports**
   Daily summary, P&L, receivables/payables aging, inventory valuation.
5. **Phase 5 — Investor Module**
   Investor capital tracking, profit-share calculation, investor statements.
6. **Phase 6 — Offline & Sync Engine**
   Convert frontend to a PWA: Service Worker + app shell caching, IndexedDB local storage, sync manager (push/pull to Rails API), conflict/exception handling, multi-device testing.
7. **Phase 7 — Polish**
   Backups, audit trail, role-based access, PWA install experience.
8. **Phase 8 (optional/future)**
   Investor read-only portal, SMS/WhatsApp reminders, weighbridge integration, multi-branch support, native app shell (webview wrapper) if still desired later.

---

## 8. Confirmed Decisions

The following were open questions in the draft and are now resolved — reflected throughout this document:

| Question | Decision |
|---|---|
| Units for seeds/oil | **kg** is the standard unit across the system |
| Extraction yield | Roughly **fixed per seed type** (can still be recorded per batch for variance tracking, but a default/expected yield % per seed type can drive quick estimates and flag unusual batches) |
| Costing method | **FIFO** — oil/byproduct cost traced back to the specific seed purchase batch(es) consumed |
| Currency | **PKR**, single currency, no multi-currency support needed |
| Site count | **Single site for now**; data model already supports adding branches later (see Section 3 and future phases) without redesign |
| Wanda/Chokar selling mode | **Both** — standard fixed-weight bags most of the time, plus **loose weight (kg)** sales when needed; chosen per sale line (see FR-9.1a, FR-3.1) |
| Barcode label timing | **Both** — labels generated at **production/packing time** (one per bag) and usable at **sale time** via scan (see FR-2.2b, FR-3.7) |
| Investor profit share | **Not fixed** — varies over time and/or per project; tracked via a share-agreement history table so past reports always use the % that was active then (see FR-8.1a, Section 5) |
| Frontend approach | **Plain HTML/CSS/JS + Rails ERB views** — no frontend framework (see Section 3.2) |

### 8.1 Still Open (fill in when known / during development)
- [ ] Exact **make/model** of the barcode-enabled scale, and whether its barcode encodes weight only, or also item code/price — needed to write the barcode parser (`barcode.js`).
- [ ] Do you want the **default extraction yield %** per seed type to be a fixed reference value you enter once (e.g., "cottonseed → 12% oil"), used just to flag batches that deviate significantly — or purely informational with no alerting?
- [ ] For FIFO costing: when a production batch consumes seed from **multiple purchase batches at once**, should cost be split proportionally automatically (standard FIFO), or do you want the option to manually pick which purchase batch a production run draws from?
- [ ] Do you need multi-user simultaneous access on the **same local device/browser**, or one user per browser session is fine?

---

*End of document.*
