class Inventories::IndexService
  def initialize(params)
    @params = params
    @item = params[:item]
    @warehouse = params[:warehouse]
    @business_partner = params[:business_partner]
    @transaction_type = params[:transaction_type]
    @transaction_date = params[:transaction_date]
  end

  def call
    Inventory.includes(:item, :warehouse, :business_partner)
             .then { |scope| filter_by_item(scope) }
             .then { |scope| filter_by_warehouse(scope) }
             .then { |scope| filter_by_business_partner(scope) }
             .then { |scope| filter_by_transaction_type(scope) }
             .then { |scope| filter_by_transaction_date(scope) }
             .order(transaction_date: :desc, created_at: :desc)
             .paginate(page: @params[:page], per_page: 20)
  end

  def grouped_by_item
    call.group_by(&:item_id).map do |item_id, rows|
      item = rows.first.item
      warehouses = rows.group_by(&:warehouse_id).map do |warehouse_id, warehouse_rows|
        warehouse = warehouse_rows.first.warehouse
        {
          warehouse: warehouse,
          rows: warehouse_rows.sort_by { |row| [row.transaction_date, row.id] },
          available_quantity: warehouse_rows.sum { |row| row.signed_quantity.to_d },
          remaining_quantity: warehouse_rows.sum { |row| row.remaining_quantity.to_d }
        }
      end

      {
        item: item,
        rows: rows.sort_by { |row| [row.transaction_date, row.id] },
        warehouses: warehouses,
        total_quantity: rows.sum { |row| row.signed_quantity.to_d }
      }
    end
  end

  private

  def filter_by_item(scope)
    return scope if @item.blank?

    scope.where(item_id: @item)
  end

  def filter_by_warehouse(scope)
    return scope if @warehouse.blank?

    scope.where(warehouse_id: @warehouse)
  end

  def filter_by_business_partner(scope)
    return scope if @business_partner.blank?

    scope.where(business_partner_id: @business_partner)
  end

  def filter_by_transaction_type(scope)
    return scope if @transaction_type.blank?

    scope.where(transaction_type: @transaction_type)
  end

  def filter_by_transaction_date(scope)
    return scope if @transaction_date.blank?

    scope.where(transaction_date: @transaction_date)
  end
end
