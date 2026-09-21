class Inventory::BalanceService
  def initialize(item_id:, warehouse_id:)
    @item_id = item_id
    @warehouse_id = warehouse_id
  end

  def call
    ::Inventory.where(item_id: @item_id, warehouse_id: @warehouse_id).sum do |entry|
      entry.signed_quantity
    end
  end
end

