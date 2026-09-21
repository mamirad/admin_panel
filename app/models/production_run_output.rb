class ProductionRunOutput < ApplicationRecord
  belongs_to :production_run
  belongs_to :item
  enum :status, { pending: 0, completed: 1, canceled: 2 }

  validates :production_run_id, :item_id, :quantity_produced, :market_value_per_unit, :allocated_cost, presence: true
  validates :quantity_produced, :market_value_per_unit, :allocated_cost, numericality: { greater_than: 0 }

  after_create :create_inventory_entry, if: :production_run_completed?

  def production_run_completed?
    production_run.completed?
  end

  def create_inventory_entry
    Inventory.create!(
      item: item,
      warehouse: production_run.inventory.warehouse,
      transaction_type: :production_output,
      quantity: quantity_produced,
      unit_purchase_cost: allocated_cost,
      unit_sale_cost: market_value_per_unit,
      unit_of_measure: production_run.inventory.unit_of_measure,
      status: :active,
      description: "Production output for Production Run ##{production_run.id}",
      batch_number: "PR-#{production_run.id}-OUT-#{id}",
      transaction_date: production_run.production_date,
      reference_type: "ProductionRunOutput",
      reference_id: id,
      note: "Production output"
    )
  end

  def output_category
    production_run&.raw_material_item && ProductionYieldRule.find_by(input_item: production_run.raw_material_item, output_item: item)&.output_category
  end
end
