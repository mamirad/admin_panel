class InventoryTransfer < ApplicationRecord
  belongs_to :inventory
  belongs_to :source_warehouse, class_name: "Warehouse"
  belongs_to :destination_warehouse, class_name: "Warehouse"

  enum :status, { pending: 0, completed: 2 }, default: :pending

  validates :inventory_id, :source_warehouse_id, :destination_warehouse_id, :quantity, :transfer_date, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validate :source_and_destination_must_differ
  validate :enough_stock_available_for_transfer

  after_create :create_transfer_inventory_entries

  def self.available_balance_for(item_id:, warehouse_id:)
    Inventory.where(item_id: item_id, warehouse_id: warehouse_id).sum(&:signed_quantity)
  end

  def item
    inventory&.item
  end

  def create_transfer_inventory_entries
    Inventory.transaction do
      raise ArgumentError, "Insufficient stock available for transfer" if inventory.remaining_quantity < quantity.to_d

      Inventory.create!(
        item: inventory.item,
        warehouse: destination_warehouse,
        business_partner: inventory.business_partner,
        transaction_type: :transfer_out,
        quantity: quantity,
        unit_purchase_cost: inventory.unit_purchase_cost,
        unit_sale_cost: inventory.unit_sale_cost,
        unit_of_measure: inventory.unit_of_measure,
        status: :active,
        description: "Transfer out to #{destination_warehouse.name}",
        batch_number: inventory.batch_number.presence || "TR-#{id}-SRC",
        transaction_date: transfer_date,
        reference_type: "InventoryTransfer",
        reference_id: id,
        note: note.presence || "Transfer to other warehouse"
      )


      inventory.update!(remaining_quantity: inventory.remaining_quantity - quantity.to_d)
    end
  end

  private

  def source_and_destination_must_differ
    return if source_warehouse_id.blank? || destination_warehouse_id.blank?
    return unless source_warehouse_id == destination_warehouse_id

    errors.add(:destination_warehouse_id, "must be different from source warehouse")
  end

  def enough_stock_available_for_transfer
    return if inventory.blank? || quantity.blank? || source_warehouse_id.blank?
    available_stock = Inventory.available_quantity(item_id: inventory.item_id, warehouse_id: source_warehouse_id)
    return unless available_stock < quantity.to_d

    errors.add(:quantity, "exceeds available stock in source warehouse")
  end
end
