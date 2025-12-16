class Voucher < ApplicationRecord
  belongs_to :voucherable, polymorphic: true
  enum :voucher_type, [:BRV, :BPV, :CRV, :CPV, :JV]
  enum :status, [:pending, :approved, :rejected]

  attr_accessor :account
end
