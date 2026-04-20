# app/services/inventory/plutus_poster.rb
class Inventory::PlutusPoster
  def initialize(txn)
    @txn = txn
    @amount = txn.quantity.abs * txn.unit_cost
  end

  def call
    case @txn.transaction_type
    when "import_purchase", "local_purchase"
      purchase_entry

    when "export_sale", "local_sale"
      sale_cogs_entry

    when "manufacturing_issue"
      manufacturing_issue_entry

    when "manufacturing_receipt"
      manufacturing_receipt_entry

    when "adjustment"
      adjustment_entry

    when "opening_balance"
      opening_balance_entry
    end
  end

  private

  # ---------------- ACCOUNTS ----------------

  def inventory_account
    Plutus::Account.find_by!(name: "Inventory")
  end

  def cogs_account
    Plutus::Account.find_by!(name: "COGS")
  end

  def sales_account
    Plutus::Account.find_by!(name: "Sales Revenue")
  end

  def ap_account
    Plutus::Account.find_by!(name: "Accounts Payable")
  end

  def wip_account
    Plutus::Account.find_by!(name: "Work In Progress")
  end

  def adjustment_account
    Plutus::Account.find_by!(name: "Inventory Adjustment")
  end

  def opening_equity_account
    Plutus::Account.find_by!(name: "Opening Balance Equity")
  end

  # ---------------- ENTRIES ----------------

  # 1️⃣ PURCHASE
  def purchase_entry
    Plutus::Entry.create!(
      description: "Inventory Purchase",
      reference: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
      ],
      credits: [
        { account: ap_account, amount: @amount }
      ]
    )
  end

  # 2️⃣ SALE (COGS ONLY – revenue handled elsewhere)
  def sale_cogs_entry
    Plutus::Entry.create!(
      description: "COGS for Sale",
      reference: @txn,
      debits: [
        { account: cogs_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  # 3️⃣ RAW MATERIAL ISSUE
  def manufacturing_issue_entry
    Plutus::Entry.create!(
      description: "Raw Material Issued to Production",
      reference: @txn,
      debits: [
        { account: wip_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  # 4️⃣ FINISHED GOODS RECEIPT
  def manufacturing_receipt_entry
    Plutus::Entry.create!(
      description: "Finished Goods Produced",
      reference: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
      ],
      credits: [
        { account: wip_account, amount: @amount }
      ]
    )
  end

  # 5️⃣ ADJUSTMENT
  def adjustment_entry
    Plutus::Entry.create!(
      description: "Inventory Adjustment",
      reference: @txn,
      debits: [
        { account: adjustment_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  # 6️⃣ OPENING BALANCE
  def opening_balance_entry
    Plutus::Entry.create!(
      description: "Opening Inventory Balance",
      reference: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
      ],
      credits: [
        { account: opening_equity_account, amount: @amount }
      ]
    )
  end
end
