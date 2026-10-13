class ProductionRunInput < ApplicationRecord
  belongs_to :production_run, inverse_of: :production_run_inputs
  belongs_to :inventory

  validates :inventory_id, :quantity_consumed, presence: true
  validates :quantity_consumed, numericality: { greater_than: 0 }
  validates :quantity_wasted, numericality: { greater_than_or_equal_to: 0 }
  validates :inventory_id, uniqueness: { scope: :production_run_id }
  validate :wasted_quantity_cannot_exceed_consumed_quantity
  validate :quantity_cannot_exceed_available_inventory
  validate :wastage_requires_positive_inventory_unit_cost

  private

  def wasted_quantity_cannot_exceed_consumed_quantity
    return if quantity_wasted.blank? || quantity_consumed.blank?
    return unless quantity_wasted.to_d > quantity_consumed.to_d

    errors.add(:quantity_wasted, "cannot exceed quantity consumed")
  end

  def quantity_cannot_exceed_available_inventory
    return if inventory.blank? || quantity_consumed.blank?
    return unless quantity_consumed.to_d > inventory.remaining_quantity.to_d

    errors.add(:quantity_consumed, "exceeds the available inventory quantity")
  end

  def wastage_requires_positive_inventory_unit_cost
    return if quantity_wasted.blank? || quantity_wasted.to_d.zero? || inventory.blank?
    return if inventory.unit_purchase_cost.to_d.positive?

    errors.add(:quantity_wasted, "requires an inventory unit cost greater than zero")
  end
end
