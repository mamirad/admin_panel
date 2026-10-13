class ProductionRun < ApplicationRecord
  include HasPlutusEntry

  belongs_to :output_warehouse, class_name: "Warehouse"
  has_many :production_run_inputs, inverse_of: :production_run, dependent: :destroy
  has_many :production_run_outputs, dependent: :destroy
  accepts_nested_attributes_for :production_run_inputs, allow_destroy: true

  enum :status, { pending: 0, completed: 1, canceled: 2 }

  validates :output_warehouse_id, :production_date, presence: true
  validate :must_have_production_inputs
  validate :inventory_inputs_must_be_unique

  after_create :process_production
  after_update :create_production_out_inventory, if: :completed_status_changed?

  def create_production_out_inventory
    return unless completed?

    production_run_outputs.each(&:create_inventory_entry)
  end

  def outputs_for_quantity(quantity, item)
    ProductionYieldRule.for_input_item(item).reject(&:waste?).map do |rule|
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

  def must_have_production_inputs
    errors.add(:production_run_inputs, "must include at least one material") if production_run_inputs.reject(&:marked_for_destruction?).empty?
  end

  def inventory_inputs_must_be_unique
    inventory_ids = production_run_inputs.reject(&:marked_for_destruction?).filter_map(&:inventory_id)
    errors.add(:production_run_inputs, "cannot include the same inventory lot more than once") if inventory_ids.uniq.length != inventory_ids.length
  end

  def process_production
    production_run_inputs.each do |input|
      input.inventory.with_lock do
        if input.inventory.remaining_quantity.to_d < input.quantity_consumed.to_d
          input.errors.add(:quantity_consumed, "exceeds the available inventory quantity")
          raise ActiveRecord::RecordInvalid.new(input)
        end

        input.inventory.update!(remaining_quantity: input.inventory.remaining_quantity.to_d - input.quantity_consumed.to_d)
      end
    end

    build_production_outputs
    post_wastage_entries
  end

  def build_production_outputs
    output_components = production_run_inputs.flat_map do |input|
      outputs_for_quantity(input.quantity_consumed, input.inventory.item)
    end
    output_components.group_by { |output| output[:item_id] }.each do |item_id, components|
      quantity = components.sum { |output| output[:quantity_produced].to_d }
      next unless quantity.positive?

      ProductionRunOutput.create!(
        production_run: self,
        item_id: item_id,
        status: status,
        quantity_produced: quantity,
        market_value_per_unit: weighted_unit_value(components, :market_value_per_unit, quantity),
        allocated_cost: weighted_unit_value(components, :allocated_cost, quantity)
      )
    end
  end

  def weighted_unit_value(components, field, total_quantity)
    components.sum { |output| output[field].to_d * output[:quantity_produced].to_d }.to_d / total_quantity
  end

  def post_wastage_entries
    wastage_inputs = production_run_inputs.select { |input| input.quantity_wasted.to_d.positive? }
    return if wastage_inputs.empty?

    wastage_account = Plutus::Account.find_or_create_by!(name: "Production Wastage", type: "Plutus::Expense")
    work_in_progress_account = Plutus::Account.find_by!(name: "Work In Progress")

    wastage_inputs.each do |input|
      amount = input.quantity_wasted.to_d * input.inventory.unit_purchase_cost.to_d
      Plutus::Entry.create!(
        description: wastage_description(input),
        date: production_date,
        commercial_document: self,
        debits: [{ account: wastage_account, amount: amount }],
        credits: [{ account: work_in_progress_account, amount: amount }]
      )
    end
  end

  def wastage_description(input)
    description = "Wastage for #{input.inventory.item.name}: #{input.quantity_wasted} #{input.inventory.unit_of_measure} (Production Run ##{id})"
    description += " - #{input.waste_reason}" if input.waste_reason.present?
    description
  end

end
