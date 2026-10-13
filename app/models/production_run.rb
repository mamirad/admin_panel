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

    production_run_outputs.each do |output|
      output.update!(status: :completed) unless output.completed?
      output.create_inventory_entry
    end
    post_completion_cost_entries
  end

  def outputs_for_quantity(quantity, item)
    ProductionYieldRule.for_input_item(item).reject(&:waste?).map do |rule|
      {
        item_id: rule.output_item_id,
        quantity_produced: rule.quantity_for(quantity),
        market_value_per_unit: rule.sale_price.presence || 0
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
    post_material_issue_entry
  end

  def build_production_outputs
    output_components = production_run_inputs.flat_map do |input|
      outputs_for_quantity(input.quantity_consumed, input.inventory.item)
    end
    total_output_value = output_components.sum do |output|
      output[:quantity_produced].to_d * output[:market_value_per_unit].to_d
    end
    output_components.group_by { |output| output[:item_id] }.each do |item_id, components|
      quantity = components.sum { |output| output[:quantity_produced].to_d }
      next unless quantity.positive?

      market_value = weighted_unit_value(components, :market_value_per_unit, quantity)
      ProductionRunOutput.create!(
        production_run: self,
        item_id: item_id,
        status: status,
        quantity_produced: quantity,
        market_value_per_unit: market_value,
        allocated_cost: allocated_unit_cost(components, quantity, total_output_value)
      )
    end
  end

  def allocated_unit_cost(components, quantity, total_output_value)
    total_material_cost = production_run_inputs.sum do |input|
      input.quantity_consumed.to_d * input.inventory.unit_purchase_cost.to_d
    end
    wastage_cost = production_run_inputs.sum do |input|
      input.quantity_wasted.to_d * input.inventory.unit_purchase_cost.to_d
    end
    output_cost_pool = total_material_cost - wastage_cost
    item_output_value = components.sum do |component|
      component[:quantity_produced].to_d * component[:market_value_per_unit].to_d
    end
    return BigDecimal("0") unless total_output_value.positive?

    (output_cost_pool * item_output_value / total_output_value / quantity).round(2)
  end

  def weighted_unit_value(components, field, total_quantity)
    components.sum { |output| output[field].to_d * output[:quantity_produced].to_d }.to_d / total_quantity
  end

  def post_material_issue_entry
    material_cost = production_run_inputs.sum do |input|
      input.quantity_consumed.to_d * input.inventory.unit_purchase_cost.to_d
    end
    return unless material_cost.positive?

    inventory_account = Plutus::Account.find_by!(name: "Inventory")
    work_in_progress_account = Plutus::Account.find_by!(name: "Work In Progress")
    Plutus::Entry.create!(
      description: "Raw materials issued to Production Run ##{id}",
      date: production_date,
      commercial_document: self,
      debits: [{ account: work_in_progress_account, amount: material_cost }],
      credits: [{ account: inventory_account, amount: material_cost }]
    )
  end

  def post_completion_cost_entries
    wastage_inputs = production_run_inputs.select { |input| input.quantity_wasted.to_d.positive? }
    work_in_progress_account = Plutus::Account.find_by!(name: "Work In Progress")

    if wastage_inputs.any?
      wastage_account = Plutus::Account.find_or_create_by!(name: "Production Wastage", type: "Plutus::Expense")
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

    material_cost = production_run_inputs.sum do |input|
      input.quantity_consumed.to_d * input.inventory.unit_purchase_cost.to_d
    end
    wastage_cost = wastage_inputs.sum do |input|
      input.quantity_wasted.to_d * input.inventory.unit_purchase_cost.to_d
    end
    output_cost = production_run_outputs.sum do |output|
      output.quantity_produced.to_d * output.allocated_cost.to_d
    end
    variance = material_cost - wastage_cost - output_cost
    return if variance.zero?

    variance_account = Plutus::Account.find_or_create_by!(
      name: "Production Cost Variance",
      type: "Plutus::Expense"
    )
    debit = variance.positive? ? variance_account : work_in_progress_account
    credit = variance.positive? ? work_in_progress_account : variance_account
    Plutus::Entry.create!(
      description: "Production cost allocation variance for Run ##{id}",
      date: production_date,
      commercial_document: self,
      debits: [{ account: debit, amount: variance.abs }],
      credits: [{ account: credit, amount: variance.abs }]
    )
  end

  def wastage_description(input)
    description = "Wastage for #{input.inventory.item.name}: #{input.quantity_wasted} #{input.inventory.unit_of_measure} (Production Run ##{id})"
    description += " - #{input.waste_reason}" if input.waste_reason.present?
    description
  end

end
