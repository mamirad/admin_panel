class ProductionRun < ApplicationRecord
  belongs_to :inventory
  has_many :production_run_outputs, dependent: :destroy

  enum :status, { pending: 0, completed: 1, canceled: 2 }

  def raw_material_item
    inventory&.item
  end

  validates :inventory_id, :quantity_consumed, :production_date, presence: true
  validates :quantity_consumed, numericality: { greater_than: 0 }

  after_create :create_production_run_outputs
  after_update :create_production_out_inventory, if: :completed_status_changed?

  def create_production_run_outputs
    raise "Insufficient inventory quantity" if inventory.remaining_quantity < quantity_consumed.to_d

    build_outputs_for_current_inventory
    inventory.update!(remaining_quantity: inventory.remaining_quantity - quantity_consumed.to_d)
  end

  def create_production_out_inventory
    return unless completed?
    return if production_run_outputs.any? && Inventory.exists?(reference_type: "ProductionRun", reference_id: id)

    create_production_run_outputs
  end

  def outputs_for_quantity(quantity, item)
    ProductionYieldRule.for_input_item(item).map do |rule|
      {
        item_id: rule.output_item_id,
        quantity_produced: rule.quantity_for(quantity),
        market_value_per_unit: rule.sale_price.presence || 0,
        allocated_cost: rule.cost.presence || 0
      }
    end
  end

  private

  def completed_status_changed?
    saved_change_to_status? && completed?
  end

  def build_outputs_for_current_inventory
    item = raw_material_item
    return [] if item.blank?

    outputs = outputs_for_quantity(quantity_consumed, item)
    return if outputs.empty?

    outputs.each do |output_attrs|
      ProductionRunOutput.create!(
        production_run: self,
        item_id: output_attrs[:item_id],
        status: status,
        quantity_produced: output_attrs[:quantity_produced],
        market_value_per_unit: output_attrs[:market_value_per_unit],
        allocated_cost: output_attrs[:allocated_cost]
      )
    end
  end
end
