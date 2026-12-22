class Expense < ApplicationRecord
  include HasPlutusEntry

  belongs_to :inventory, optional: true
  belongs_to :expense_account, class_name: "Plutus::Expense", optional: true
  belongs_to :payment_account, class_name: "Plutus::Asset", optional: true

  validates :date_at, presence: true
  validates :amount, numericality: { greater_than: 0 }
  validates :expense_account, :payment_account, presence: true

  after_save :persist_plutus_entries
  before_destroy :remove_plutus_entries

  private

  def persist_plutus_entries
    remove_plutus_entries

    Plutus::Entry.create!(
      description: details.presence || "Expense",
      date: date_at,
      commercial_document: self,
      debits: [{ account: expense_account, amount: amount }],
      credits: [{ account: payment_account, amount: amount }]
    )
  end

  def remove_plutus_entries
    plutus_entries.includes(:credit_amounts, :debit_amounts).each do |entry|
      entry.credit_amounts.destroy_all
      entry.debit_amounts.destroy_all
      entry.destroy!
    end
  end
end
