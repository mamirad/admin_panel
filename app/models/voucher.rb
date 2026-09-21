class Voucher < ApplicationRecord
  include HasPlutusEntry

  belongs_to :voucherable, polymorphic: true, optional: true

  enum :voucher_type, [:BRV, :BPV, :CRV, :CPV, :JV]
  enum :status, [:pending, :approved, :rejected]

  attr_accessor :from, :to

  after_save :persist_platus_entries

  def persist_platus_entries

    credit = Plutus::Account.find(from)
    debit = Plutus::Account.find(to)
    entry = Plutus::Entry.new(
      description: detail,
      commercial_document: self,
      debits: [
        { account: debit, amount: amount }],
      credits: [
        { account: credit, amount: amount }])
    entry.save!
  rescue => e
    errors.add(:base, e.message)
    raise
  end
end
