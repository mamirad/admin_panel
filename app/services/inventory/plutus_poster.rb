# app/services/inventory/plutus_poster.rb
class Inventory::PlutusPoster
  def initialize(txn)
    @txn = txn
    expense = @txn.expenses.sum(:amount).to_d
    @amount = (@txn.quantity.abs * @txn.unit_purchase_cost) - expense
  end

  def call
    case @txn.transaction_type
    when "purchase"
      purchase_entry
    when "transfer_in"
      transfer_in_entry
    when "transfer_out"
      transfer_out_entry
    when "adjustment_increase", "adjustment_decrease", "write_off"
      adjustment_entry
    when "production_output"
      manufacturing_receipt_entry
    when "sale"
      sale_entry
    else
      nil
    end
  end

  private

  # ---------------- ACCOUNTS ----------------

  def inventory_account
    Plutus::Account.find_by!(name: "Inventory")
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
      description: @txn.note.presence || "Inventory Purchase",
      commercial_document: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
      ],
      credits: [
        { account: credit_account, amount: @amount }
      ]
    )
  end

  # 2️⃣ RAW MATERIAL ISSUE
  def manufacturing_issue_entry
    Plutus::Entry.create!(
      description: "Raw Material Issued to Production",
      commercial_document: @txn,
      debits: [
        { account: wip_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  # 3️⃣ TRANSFER IN / OUT
  def transfer_in_entry
    Plutus::Entry.create!(
      description: "Inventory Transfer In",
      commercial_document: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  def transfer_out_entry
    Plutus::Entry.create!(
      description: "Inventory Transfer Out",
      commercial_document: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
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
      commercial_document: @txn,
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
      commercial_document: @txn,
      debits: [
        { account: adjustment_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  def sale_entry
    Plutus::Entry.create!(
      description: "Inventory Sale",
      commercial_document: @txn,
      debits: [
        { account: inventory_account, amount: @amount }
      ],
      credits: [
        { account: inventory_account, amount: @amount }
      ]
    )
  end

  # 6️⃣ OPENING BALANCE
  def credit_account
    return ap_account if @txn.credit.blank?

    Plutus::Account.find(@txn.credit)
  end
end
