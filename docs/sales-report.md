# Daily Sales PDF Report: Implementation Spec

## 1. Goal

Add a "Download Sales Report (PDF)" feature to the Sales module. The user picks a date (default: today). The system generates a PDF with 3 tables and a day-end cash calculation.

---

## 2. Decisions to confirm first (read this before coding)

These points in the requirement can give wrong numbers if not clear. Defaults are given so you can start. Change them if needed.

| # | Question | Default used in this spec |
|---|----------|---------------------------|
| 1 | In Table 3 (credit/udhaar), is `total` the full line total or only the **unpaid** part of a partially paid sale? | **Unpaid part only.** If a customer buys 1000 and pays 600, the credit amount is 400. Using the full 1000 would subtract too much in the closing balance. |
| 2 | Table 1 "total amount" for a partially paid sale: full amount or paid amount? | **Full line amount.** Credit is subtracted later in the calculation. Paid-by shows the method of the paid part. |
| 3 | JazzCash and bank money is not in the shop drawer. Should it count in "money that should exist in shop"? | **Report both**: show a cash-only figure and an all-methods figure (see section 6). Your original formula uses all methods. |
| 4 | Old udhaar recovered today (customer pays an old balance)? | **Out of scope for v1.** Add later as a separate "Recoveries" line. |
| 5 | Expenses and purchases paid from cash today? | **Out of scope for v1.** The "cash" account balance should already include them if they are posted there. |
| 6 | Name "gain" | In the code and PDF use **"Net Collected Sales"** (`closing - opening`). It is not profit, so the name "gain" can confuse. Change if you prefer. |

---

## 3. Data needed (adapt to your schema)

You said the sale module already works. Map these to your real tables/columns.

- **sales**: id, sale_date, customer_id, total_amount, paid_amount
- **sale_items**: sale_id, product_id, qty, rate, line_total
- **payments** (or a field on sales): sale_id, method (`cash` | `jazz_cash` | `bank`), amount
- **customers**: id, name
- **products**: id, name
- **accounts**: id, name, type
- **account_transactions** (ledger): id, account_id, date, debit/credit or signed amount

### New: `cash_in_shop` account

- Create an account named **Cash in Shop** (a unique code such as `cash_in_shop`).
- This is the money kept in the shop drawer (float).
- Add a way to set/update its balance (a manual entry or an "adjust balance" screen).
- Seed it with a migration or seeder so it exists in every shop.

---

## 4. Report tables

All tables filter by the selected date (`sale_date = :report_date`).

### Table 1: Sold Products Detail

| Customer | Product Name | Qty | Total Amount | Paid By |
|---|---|---|---|---|

- One row per sale item.
- **Sort**: product name ASC, then customer name ASC.
- **Paid By**: `Cash`, `JazzCash`, `Bank`. For partial or credit sales show the method of the paid part. If nothing is paid, show `Credit`. If a sale has mixed methods, show `Cash + JazzCash` or similar.
- **Last row**: `TOTAL` = sum of Total Amount. This value is `table1_total`.
- Walk-in customers: show `Walk-in` if customer is empty.

### Table 2: Sale Summary by Product

| Product | Qty | Total |
|---|---|---|

- Group by product. Sum qty and sum line total.
- Sort by product name ASC.
- **Last row**: `TOTAL` = sum of Total. It must equal `table1_total`. Use this as a self-check.

### Table 3: Credit (Udhaar) Sales

| Customer | Product | Rate | Qty | Total |
|---|---|---|---|---|

- Include only sales where `paid_amount < total_amount`.
- **Total** = unpaid amount for that line (see decision #1).
- For a partially paid sale with many items, spread the unpaid amount across items in proportion to line total. Or show the unpaid amount once at sale level. Pick one and keep it consistent.
- **Last row**: `TOTAL`. This value is `credit_total`.

---

## 5. Calculations

Let `D` = report date (for example 2 Nov).

```
opening_balance      = balance of "cash" account at end of (D - 1)      # e.g. 1 Nov
total_sale_amount    = opening_balance + table1_total
closing_balance      = total_sale_amount - credit_total
net_collected_sales  = closing_balance - opening_balance      # "gain"
cash_in_shop         = current balance of "Cash in Shop" account
expected_at_day_end  = net_collected_sales + cash_in_shop
```

### Opening balance rule

- Sum all ledger entries of the `cash` account with `date < D` (strictly before the report date).
- Do **not** include any entry from date `D`.
- Use the shop's local time zone for "date". Be careful with UTC vs local time near midnight.

### Worked example

| Item | Value |
|---|---|
| opening_balance (1 Nov) | 50,000 |
| table1_total | 30,000 |
| total_sale_amount | 80,000 |
| credit_total | 5,000 |
| closing_balance | 75,000 |
| net_collected_sales | 25,000 |
| cash_in_shop | 10,000 |
| **expected_at_day_end** | **35,000** |

### Optional second figure (recommended)

Because JazzCash and bank amounts are not physical cash, also show:

```
cash_only_collected = (sum of cash payments today)
expected_cash_in_drawer = cash_only_collected + cash_in_shop
```

Show it as a separate line in the PDF so the shop owner can match it with the real drawer.

---

## 6. PDF layout

1. **Header**: shop name, "Daily Sales Report", report date, generated-at time.
2. **Table 1** (with total row).
3. **Table 2** (with total row).
4. **Table 3** (with total row).
5. **Summary box**:

   | Label | Amount |
   |---|---|
   | Opening Balance (cash, end of previous day) | |
   | Total Sale Amount (opening + sales) | |
   | Less: Credit (Udhaar) | |
   | Closing Balance | |
   | Net Collected Sales (closing - opening) | |
   | Cash in Shop (drawer) | |
   | **Amount That Should Exist in Shop at Day End** | |

6. **Footer**: page numbers.

Formatting rules:
- Amounts right-aligned with thousand separators and 2 decimals (or 0 decimals if you only use whole rupees).
- Repeat the table header row on each new page.
- Total rows in bold with a top border.
- Keep tables from splitting a row across pages.

---

## 7. Implementation steps

1. **Account**: add the `cash_in_shop` account (migration or seeder) and a screen/endpoint to set its balance.
2. **Query layer**: create a service/class `DailySalesReport` with these methods, each with a unit test:
   - `sold_items(date)` (Table 1 rows, sorted)
   - `product_summary(date)` (Table 2 rows)
   - `credit_sales(date)` (Table 3 rows)
   - `opening_balance(date)`
   - `summary(date)` (all calculations in section 5)
3. **Endpoint**: `GET /sales/report.pdf?date=YYYY-MM-DD`. Default to today. Validate the date and reject future dates.
4. **PDF generator**: render the data from step 2 into a PDF using the PDF library already used in the project (or one that fits your stack).
5. **UI**: add a date picker and a "Download PDF Report" button on the Sales page.
7. **Edge cases**: handle empty days (show "No sales" rows and zero totals, do not crash).

Keep money math in integer minor units or a decimal type. Do not use floating point.

---

---

## 9. Acceptance checklist

- [ ] `cash_in_shop` account exists and its balance can be edited
- [ ] PDF downloads for any selected date
- [ ] Table 1 sorted by product, then customer, with total row
- [ ] Table 2 grouped by product, with total row equal to Table 1 total
- [ ] Table 3 shows only credit sales, with total row
- [ ] Summary box matches the formulas in section 5
- [ ] Empty-day report works

---

## 10. Copilot prompts (use one by one)

**Prompt 1 (data layer)**
> Read `docs/sales-report.md`. Implement the `DailySalesReport` class with `sold_items`, `product_summary`, `credit_sales`, `opening_balance` and `summary` using our existing sales, sale_items, payments and account ledger models. Follow sections 4 and 5 exactly. Use decimal-safe money math.

**Prompt 2 (account)**
> Following section 3 of `docs/sales-report.md`, add a `cash_in_shop` account with a migration/seed, plus a small screen to view and update its balance.

**Prompt 3 (PDF)**
> Using the data from `DailySalesReport`, generate the PDF layout described in section 6 of `docs/sales-report.md`. Repeat table headers on page breaks and bold the total rows.

**Prompt 4 (endpoint + UI)**
> Add `GET /sales/report.pdf?date=` and a date picker with a "Download PDF Report" button on the sales page. Default to today and block future dates.
