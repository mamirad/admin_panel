class Product < ApplicationRecord
	include HasPlutusEntry
	enum :category, [:raw_material, :finish_goods]
	enum :unit_of_measure, [:piece, :kg, :caan]
	enum :status, [:active, :disable]

	attr_accessor :credit_from

	after_create :persist_plutus_entries

	def self.category_selection
		self.categories.map{|category, id| [category.humanize, id]}
	end

	def self.unit_of_measure_selection
		self.unit_of_measures.map{|unit_of_measure, id| [unit_of_measure.humanize, id]}
	end

	def self.status_selection
		self.statuses.map{|status, id| [status.humanize, id]}
	end

	def persist_platus_entries
		acc_id = category == 'raw_material' ?  5 : 7
		total_amt = qty_on_hand * cost_price
		credit = Plutus::Account.find(credit_from)
		debit = Plutus::Account.find(acc_id)
		entry = Plutus::Entry.new(
                description: detail,
                commercial_document: self,
                debits: [
                  {account: debit, amount: total_amt}],
                credits: [
                  {account: credit, amount: total_amt}])
		entry.save!
	end
end
