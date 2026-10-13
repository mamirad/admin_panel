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
    return if Inventory.exists?(reference_type: "ProductionRunOutput", reference_id: id)

    Inventory.create!(
      item: item,
      warehouse: production_run.output_warehouse,
      transaction_type: :production_output,
      quantity: quantity_produced,
      unit_purchase_cost: allocated_cost,
      unit_sale_cost: market_value_per_unit,
      unit_of_measure: item.unit_of_measure,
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
    return unless production_run

    ProductionYieldRule.where(
      input_item_id: production_run.production_run_inputs.joins(:inventory).select("inventories.item_id"),
      output_item: item
    ).first&.output_category
  end
end
