module Inventories
  class TransactionService
    def initialize(item_id:, warehouse_id:, transaction_type:, quantity:, unit_cost:, reference: nil, unit_sale_cost: nil, note: nil, batch_number: nil, business_partner_id: nil, status: :active, description: nil, barcode: nil, expiry_date: nil, reorder_level: 0, reorder_quantity: 0, reserved_quantity: 0)
      @item_id = item_id
      @warehouse_id = warehouse_id
      @transaction_type = transaction_type.to_s
      @quantity = quantity.to_d
      @unit_cost = unit_cost.to_d
      @unit_sale_cost = unit_sale_cost.present? ? unit_sale_cost.to_d : @unit_cost
      @reference = reference
      @note = note
      @batch_number = batch_number
      @business_partner_id = business_partner_id
      @status = status.to_s
      @description = description
      @barcode = barcode
      @expiry_date = expiry_date
      @reorder_level = reorder_level.to_d
      @reorder_quantity = reorder_quantity.to_d
      @reserved_quantity = reserved_quantity.to_d
    end

    def call
      validate_transaction_type!
      validate_quantity!
      validate_availability! if decreasing?

      Inventory.transaction do
        Inventory.create!(
          item_id: @item_id,
          warehouse_id: @warehouse_id,
          business_partner_id: @business_partner_id,
          transaction_type: @transaction_type,
          quantity: @quantity.abs,
          unit_purchase_cost: @unit_cost,
          unit_sale_cost: @unit_sale_cost,
          status: @status,
          description: @description,
          barcode: @barcode,
          batch_number: @batch_number,
          expiry_date: @expiry_date,
          reorder_level: @reorder_level,
          reorder_quantity: @reorder_quantity,
          reserved_quantity: @reserved_quantity,
          transaction_date: Date.current,
          reference_type: @reference.class.name,
          reference_id: @reference.id,
          note: @note
        )
      end
    end

    private

    def validate_transaction_type!
      return if Inventory.transaction_types.key?(@transaction_type)

      raise ArgumentError, "Unsupported inventory transaction type: #{@transaction_type}"
    end

    def validate_quantity!
      raise ArgumentError, "Quantity must be greater than zero" if @quantity <= 0
    end

    def validate_availability!
      return if Inventory.available_quantity(item_id: @item_id, warehouse_id: @warehouse_id) >= @quantity

      raise ArgumentError, "Insufficient stock available for #{@transaction_type} transaction"
    end

    def decreasing?
      Inventory::DECREASE_TYPES.include?(@transaction_type)
    end
  end
end
