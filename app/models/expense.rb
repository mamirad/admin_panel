class Expense < ApplicationRecord
	include HasPlutusEntry
	attr_accessor :expense_name, :expense_payable
	after_create :persist_plutus_entries

	def persist_plutus_entries
		debit = Plutus::Expense.find(expense_name)
		credit = Plutus::Asset.find(expense_payable)
		entry = Plutus::Entry.new(
                description: details,
                date: date_at,
                commercial_document: self,
                debits: [
                  {account: debit, amount: amount}],
                credits: [
                  {account: credit, amount: amount}])
		entry.save!
	rescue => e
		errors.add(:base, e.message)
		raise
	end
end
