class Inventory < ApplicationRecord
  include HasPlutusEntry

  belongs_to :item
  belongs_to :warehouse
  belongs_to :business_partner, optional: true
  has_many :expenses, inverse_of: :inventory, dependent: :nullify
  accepts_nested_attributes_for :expenses, allow_destroy: true, reject_if: :blank_expense?

  INCREASE_TYPES = %w[purchase transfer_in adjustment_increase return_inbound production_output].freeze
  DECREASE_TYPES = %w[sale transfer_out adjustment_decrease return_outbound write_off].freeze

  enum :transaction_type, {
    purchase: 0,
    transfer_in: 1,
    transfer_out: 2,
    adjustment_increase: 3,
    adjustment_decrease: 4,
    return_inbound: 5,
    return_outbound: 6,
    production_output: 7,
    write_off: 8
  }, default: :purchase

  enum :status, {
    active: 0,
    discontinued: 1,
    out_of_stock: 2
  }, default: :active

  enum :unit_of_measure, {
    pcs: 0,
    kg: 1,
    box: 2,
    liter: 3,
    metter: 4,
    bag: 5,
    cotton: 6,
    tube: 7,
    vial: 8,
    bottle: 9,
    set: 10
  }, default: :pcs

  attr_accessor :debit, :credit, :total_inventory_amount

  validates :quantity, :unit_purchase_cost, :transaction_date, :transaction_type, presence: true
  validates :quantity, :unit_purchase_cost, numericality: { greater_than: 0 }
  validates :total_inventory_amount, numericality: { greater_than: 0 }, allow_blank: true
  validates :status, :unit_of_measure, presence: true

  before_validation :calculate_unit_purchase_cost_from_total_amount
  after_create :post_plutus_entry
  after_create :post_partner_transaction
  before_create :set_remaining_quantity

  scope :fifo, ->(item_id) { where(item_id: item_id, remaining_quantity: { gt: 0 }).order(transaction_date: :asc).first }

  def set_remaining_quantity
    self.remaining_quantity = quantity
  end

  def blank_expense?(attributes)
    attributes["amount"].blank? &&
      attributes["expense_account_id"].blank? &&
      attributes["payment_account_id"].blank? &&
      attributes["details"].blank?
  end

  def calculate_unit_purchase_cost_from_total_amount
    total_amount = total_inventory_amount.to_d
    quantity_value = quantity.to_d
    return unless total_amount.positive? && quantity_value.positive?

    expense_total = expenses.reject(&:marked_for_destruction?).sum { |expense| expense.amount.to_d }
    self.unit_purchase_cost = ((total_amount + expense_total) / quantity_value).round(3)
  end

  def signed_quantity
    increasing? ? quantity.to_d : -quantity.to_d
  end
  def signed_remaining_quantity
    increasing? ? remaining_quantity.to_d : -remaining_quantity.to_d
  end

  def increasing?
    INCREASE_TYPES.include?(transaction_type)
  end

  def decreasing?
    DECREASE_TYPES.include?(transaction_type)
  end

  def self.available_quantity(item_id:nil, warehouse_id:nil)
    query = all
    query = query.where(item_id: item_id) if item_id
    query = query.where(warehouse_id: warehouse_id) if warehouse_id
    query.sum(&:signed_remaining_quantity)
  end

  private

  def post_plutus_entry
    Inventory::PlutusPoster.new(self).call
  end

  def post_partner_transaction
    Inventory::PartnerLedgerPoster.new(self).call
  end
end
