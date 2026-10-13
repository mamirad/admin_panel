# Software Requirements Specification (SRS)
## Inventory Management Module — Raw Materials, Production Output & Stock Ledger

**Version:** 1.0
**Status:** Draft for implementation
**Owner module:** `Inventory` (existing `inventories` table)
**Related future module (out of scope for this document, integration only):** `Sale`

---

## 1. Introduction

### 1.1 Purpose
This document specifies the functional and data requirements for the Inventory module of the application. The module is responsible for tracking all stock movements — purchases, adjustments, returns, write-offs, warehouse transfers, and production of by-products from raw materials — through a single auditable ledger, and for exposing current and historical stock balances per item per warehouse.

Sale of stock (raw materials or by-products) will be implemented in a **separate `Sale` table/module in the future**. This SRS defines the **integration contract** the Inventory module must expose so that, when the Sale module is built, selling any item (raw material, oil, or cake) correctly decrements inventory and remains fully traceable back to its origin. The Inventory module itself does not own sale pricing, invoicing, or customer data.

### 1.2 Scope
In scope:
- Inventory ledger (`inventories` table) covering all non-sale transaction types.
- Production output logic for converting raw materials into one or more by-products, with cost allocation.
- Warehouse-to-warehouse transfer logic.
- Running balance and full transaction history reporting per item/warehouse.
- The integration contract for how a future `Sale` record will decrement inventory and preserve traceability.

Out of scope:
- Sale table schema, pricing rules, invoicing, customer/business-partner sales workflow (to be specified in a separate SRS when the Sale module is designed).
- Revenue recognition / GL entries for sales revenue (only COGS-side inventory decrement is addressed here).

### 1.3 Definitions
| Term | Meaning |
|---|---|
| Item | A distinct product/material (raw material or finished by-product), e.g. Mustard Seed, Mustard Oil, Mustard Cake |
| Batch | A specific quantity of an item created at one point in time (one purchase or one production run), identified by `batch_number` |
| Production Run | One event where raw material is consumed to generate one or more by-product outputs |
| Ledger | The full ordered history of `inventories` rows for an item/warehouse, with a running balance |
| Reference | A polymorphic pointer (`reference_id` / `reference_type`) linking an `inventories` row to the record that caused it (e.g. a `ProductionRun`, a future `Sale`, an `InventoryTransfer`) |

---

## 2. Overall Description

### 2.1 Product Perspective
The Inventory module is the single source of truth for stock quantity and stock valuation. Every other module that changes stock (Purchasing, Production, Transfers, and — in the future — Sales) does so **only** by writing a new `inventories` row through the module's service layer. No other module is permitted to update stock quantities directly.

### 2.2 Key Design Principle: Append-Only Ledger
The `inventories` table is treated as an **append-only ledger**, not a mutable item master:
- Every stock movement is a new row.
- `quantity` is always stored as a positive number.
- Direction (increase/decrease) is derived from `transaction_type`.
- Current balance is always a computed sum, never a manually maintained counter, to guarantee it can be reconciled against history at any time.

### 2.3 Traceability Requirement
Every unit of stock must be traceable end-to-end:
```
Raw Material Purchase → Production Run → By-Product Output → (future) Sale
```
This is achieved via:
1. `batch_number` on each `inventories` row (identifies which batch a quantity belongs to).
2. The polymorphic `reference_id` / `reference_type` columns, pointing to the `ProductionRun`, `InventoryTransfer`, or (in future) `Sale` record that caused the movement.
3. `production_run_outputs` linking each by-product batch back to the `production_run` (and therefore back to the raw material batch it was allocated from).

---

## 3. Functional Requirements

### FR-1: Transaction Types
The system shall support the following `transaction_type` values on `inventories`. Sale is included in the enum because the column already exists and future integration will use it, but **no sale-specific business logic is implemented in this module** — it is triggered externally by the future Sale module (see FR-5).

| Type | Direction | Triggered by |
|---|---|---|
| `purchase` | Increase | Purchasing workflow |
| `transfer_in` | Increase | Inventory Transfer service (destination leg) |
| `transfer_out` | Decrease | Inventory Transfer service (source leg) |
| `adjustment_increase` | Increase | Manual stock correction |
| `adjustment_decrease` | Decrease | Manual stock correction |
| `return_inbound` | Increase | Customer return |
| `return_outbound` | Decrease | Return to supplier |
| `production_output` | Increase (outputs) / Decrease (raw input) | Production Run service |
| `write_off` | Decrease | Damage / expiry / loss |
| `sale` | Decrease | **Future Sale module only** — Inventory exposes the service call; Sale module invokes it |

```ruby
INCREASE_TYPES = %w[purchase transfer_in adjustment_increase return_inbound production_output]
DECREASE_TYPES = %w[sale transfer_out adjustment_decrease return_outbound write_off]
```

### FR-2: Stock Balance Calculation
- FR-2.1: The system shall compute the **current balance** of an item in a warehouse as the sum of `signed_quantity` (positive for increase types, negative for decrease types) across all its `inventories` rows.
- FR-2.2: The system shall compute a **running balance** per row, ordered by `transaction_date, id`, using a SQL window function for performance at scale.
- FR-2.3: The full ledger query shall return every column of the `inventories` schema (barcode, batch_number, reference, unit costs, reorder levels, reserved quantity, etc.) plus the computed `running_balance`, so no separate reporting table is required.

### FR-3: Production Output (By-Products)
- FR-3.1: The system shall allow one raw material consumption event to generate one or more output items (e.g., Mustard Seed → Mustard Oil + Mustard Cake).
- FR-3.2: The system shall allocate the raw material's cost across outputs using the **relative sales value method**:
  ```
  allocated_cost(output) = total_raw_cost × (output_market_value ÷ total_market_value_of_all_outputs)
  ```
- FR-3.3: The system shall record the event in a `production_runs` record and one `production_run_outputs` record per output, capturing quantity produced, market value used, and allocated cost.
- FR-3.4: The system shall create the corresponding `inventories` rows:
  - One `production_output` (decrease) row for the raw material, referencing the `production_run`.
  - One `production_output` (increase) row per output item, referencing the same `production_run`, with `unit_purchase_cost` set to `allocated_cost ÷ quantity_produced`, and a `batch_number` unique to that run.
- FR-3.5: All rows created by one production event shall be committed atomically (all-or-nothing).

### FR-4: Warehouse Transfers
- FR-4.1: The system shall allow moving a quantity of an item from a source warehouse to a destination warehouse.
- FR-4.2: The system shall validate that `quantity ≤ (on-hand quantity − reserved_quantity)` at the source before proceeding.
- FR-4.3: The system shall lock the source item's row(s) during the check-and-decrement to prevent race conditions under concurrent requests.
- FR-4.4: The system shall create a `transfer_out` row at the source and a `transfer_in` row at the destination, both referencing the same `InventoryTransfer` record, carrying over the same `unit_purchase_cost` (a transfer does not change valuation).
- FR-4.5: The system shall support an optional `in_transit` status on `InventoryTransfer` for cases where physical transit takes time, so stock is not shown as available at the destination until receipt is confirmed.

### FR-5: Sale Integration Contract (for the future Sale module)
This section defines **what the Inventory module must provide**, not how Sale is implemented.

- FR-5.1: The Inventory module shall expose a service (e.g. `InventoryTransactionService`) that accepts: `item_id`, `warehouse_id`, `transaction_type: :sale`, `quantity`, `unit_sale_cost`, and a `reference` (the future `Sale` record), and returns a created `inventories` row.
- FR-5.2: Selling **any** item — a raw material sold directly, or a by-product like Mustard Oil or Mustard Cake — shall use the **same** service call. The item being sold is identified by `item_id`; the module does not need to know whether the item is a raw material or a by-product.
- FR-5.3: The created `inventories` row shall:
  - Decrease the balance of that specific item in that specific warehouse.
  - Store `reference_type = "Sale"` and `reference_id = <sale_id>` so the movement is traceable back to the sale that caused it.
  - Store the `unit_sale_cost` passed in (the price the item was sold at) separately from `unit_purchase_cost` (the cost basis), so gross margin per sale can be derived directly from the ledger row: `(unit_sale_cost − unit_purchase_cost) × quantity`.
- FR-5.4: The system shall validate `quantity ≤ (available balance − reserved_quantity)` for the item/warehouse before allowing the sale to be recorded, and shall reject the operation otherwise.
- FR-5.5: Because a by-product may exist in multiple batches (from multiple production runs) with different allocated `unit_purchase_cost` values, the system shall support **batch-aware cost consumption**:
  - Default strategy: **FIFO** — consume the oldest available batch(es) first, splitting the sale across batches if a single batch does not cover the full quantity.
  - The Sale module shall be able to request a **specific batch** (`batch_number`) instead, for cases where a customer requires a specific lot.
  - This ensures the `unit_purchase_cost` used for margin calculation on a sale is accurate per batch, not an average that could misstate margins across batches with very different allocated costs.
- FR-5.6: Full traceability shall be queryable in one direction from a sale: given a `Sale` record, it must be possible to walk `inventories.reference` → the consumed batch(es) → (if the item is a by-product) `production_run_outputs` → `production_runs` → the original raw material batch and its `purchase` transaction.

### FR-6: Auditability
- FR-6.1: No `inventories` row shall ever be deleted or updated after creation (append-only). Corrections are made via new `adjustment_increase` / `adjustment_decrease` rows referencing the row being corrected, with a `note` explaining the reason.
- FR-6.2: Every write to `inventories` shall occur inside a database transaction alongside any related record (`ProductionRun`, `InventoryTransfer`, or future `Sale`) so partial writes cannot occur.

---

## 4. Data Requirements

### 4.1 `inventories` (existing — ledger table)
No structural changes required beyond the composite index below. Key columns used by this spec:
- `item_id`, `warehouse_id` — what and where
- `transaction_type` — direction and cause
- `quantity` — always positive
- `unit_purchase_cost` — cost basis of this specific row/batch
- `unit_sale_cost` — populated only on `sale` rows, by the future Sale module
- `batch_number` — batch/lot identifier, required for FIFO and traceability
- `reference_id` / `reference_type` — polymorphic link to the causing record (`ProductionRun`, `InventoryTransfer`, future `Sale`)
- `reserved_quantity` — quantity earmarked against pending sales/orders, excluded from availability checks

### 4.2 Production run inputs
Each production run can consume multiple inventory lots. `production_run_inputs` stores the inventory lot, consumed quantity, and any wastage for that material. Each input item's yield rules independently determine its contribution to the run outputs.

### 4.3 New table: `production_runs`
| Column | Type | Notes |
|---|---|---|
| `output_warehouse_id` | bigint | FK to warehouse receiving all outputs |
| `production_date` | date | |
| `reference_no` | string | |

### 4.4 New table: `production_run_outputs`
| Column | Type | Notes |
|---|---|---|
| `production_run_id` | bigint | FK |
| `item_id` | bigint | the by-product produced |
| `quantity_produced` | decimal | |
| `market_value_per_unit` | decimal | used for allocation |
| `allocated_cost` | decimal | computed |

### 4.5 New table: `inventory_transfers`
| Column | Type | Notes |
|---|---|---|
| `item_id` | bigint | |
| `source_warehouse_id` | bigint | |
| `destination_warehouse_id` | bigint | |
| `quantity` | decimal | |
| `status` | string | pending / in_transit / completed |
| `reference_no` | string | |
| `transfer_date` | date | |

### 4.6 Required index
```ruby
add_index :inventories, [:item_id, :warehouse_id, :transaction_date],
  name: "index_inventories_on_item_warehouse_date"
```
A further index on `[:item_id, :warehouse_id, :batch_number]` is recommended once FIFO batch consumption (FR-5.5) is implemented.

---

## 5. External Interface Requirements

### 5.1 `InventoryTransactionService`
Single entry point for all non-transfer, non-production movements (adjustments, returns, write-offs, and — once built — sales).

Inputs: `item_id`, `warehouse_id`, `transaction_type`, `quantity`, `unit_cost` (purchase or sale cost depending on type), `reference` (optional polymorphic record), `reason`/`note` (optional).

Output: the created `inventories` row, or a validation error if resulting balance would go negative.

### 5.2 `ProductionRunService`
Inputs: `production_run_inputs` (array of `{ inventory, quantity_consumed, quantity_wasted, waste_reason }`), `output_warehouse`, and `production_date`. Each input's yield rules contribute to the run's combined outputs.

Output: the created `ProductionRun` with its `production_run_outputs`, and the corresponding `inventories` rows.

Accounting: issuing materials debits Work In Progress and credits Inventory at the selected inventory lots' unit costs. On completion, finished outputs are debited to Inventory and credited to Work In Progress, with their cost allocated by relative sales value. Actual input wastage is expensed at the input lot cost. Any remainder from unit-cost rounding is posted to Production Cost Variance so the run's WIP balance clears.

### 5.3 `InventoryTransferService`
Inputs: `item_id`, `source_warehouse`, `destination_warehouse`, `quantity`.

Output: the created `InventoryTransfer` and its two `inventories` rows.

### 5.4 Ledger query endpoint
`GET /inventories/ledger?item_id=&warehouse_id=` → full history with `running_balance`, as specified in FR-2.3.

### 5.5 Balance query endpoint
`GET /inventories/balance?item_id=&warehouse_id=` → current balance only (lightweight, for stock checks before a sale or transfer).

---

## 6. Non-Functional Requirements

- **NFR-1 (Atomicity):** All multi-row writes (production runs, transfers, and future sales) must be wrapped in a single database transaction.
- **NFR-2 (Concurrency safety):** Any operation that checks available quantity before decrementing must use row-level locking to prevent overselling under concurrent requests.
- **NFR-3 (Performance):** Ledger and balance queries must use SQL aggregation/window functions, not in-memory Ruby loops, so performance remains acceptable as transaction volume grows.
- **NFR-4 (Auditability):** Every stock change must be attributable to a specific, queryable cause (a referenced record and a transaction type) — no anonymous quantity edits.
- **NFR-5 (Extensibility):** Adding the future `Sale` module must require no changes to the `inventories` schema or to `INCREASE_TYPES`/`DECREASE_TYPES` — only a new caller of `InventoryTransactionService` with `transaction_type: :sale`.

---

## 7. Acceptance Criteria (for this phase, excluding Sale table build-out)

1. Given a raw material purchase, the item's balance in the ledger increases by the purchased quantity, and the ledger row shows `transaction_type: purchase`.
2. Given a production run consuming raw material into two by-products, the system creates one decrease row for the raw material and two increase rows for the outputs, with allocated costs summing exactly to the raw material cost consumed, all in one atomic transaction.
3. Given a transfer between two warehouses, the source balance decreases and the destination balance increases by the same quantity, and both rows reference the same `InventoryTransfer`.
4. Given a request for the ledger of any item/warehouse, the response includes every schema column plus a correct running balance that matches `current_balance` at the final row.
5. The `InventoryTransactionService` interface accepts `transaction_type: :sale` today (schema/enum ready) even though no Sale module calls it yet, confirming the integration point is in place for future use without further Inventory-side changes.
