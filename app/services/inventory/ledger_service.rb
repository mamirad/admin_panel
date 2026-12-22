class Inventory::LedgerService
  def initialize(item_id:, warehouse_id: nil)
    @item_id = item_id
    @warehouse_id = warehouse_id
  end

  def call
    scope = ::Inventory.where(item_id: @item_id)
    scope = scope.where(warehouse_id: @warehouse_id) if @warehouse_id.present?

    increase_codes = Inventory.transaction_types.values_at(*Inventory::INCREASE_TYPES)

    case_sql = ActiveRecord::Base.sanitize_sql_array([
      "CASE WHEN transaction_type IN (?) THEN quantity ELSE -quantity END",
      increase_codes
    ])

    scope.order(transaction_date: :desc).select(
      "inventories.*, SUM(#{case_sql}) OVER (ORDER BY transaction_date, id ROWS UNBOUNDED PRECEDING) AS running_balance"
    )
  end
end

