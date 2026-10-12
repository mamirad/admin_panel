module Dashboard
  class StockAlerts
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "stock_alerts", period.cache_key], expires_in: 60.seconds) do
        {
          low_stock: low_stock,
          expiring_soon: expiring_soon,
          warehouse_values: warehouse_values
        }
      end
    end

    def dead_stock
      Rails.cache.fetch(["dashboard", "dead_stock", period.cache_key], expires_in: 60.seconds) do
        dead_stock_data
      end
    end

    private

    attr_reader :period

    def low_stock
      scope = Inventory.joins(:item)
                       .group("items.id", "items.name")
                       .having("SUM(inventories.remaining_quantity) <= MAX(inventories.reorder_level)")
      rows = scope.order(Arel.sql("SUM(inventories.remaining_quantity) ASC"))
                  .limit(5)
                  .pluck(
                    "items.id",
                    "items.name",
                    Arel.sql("SUM(inventories.remaining_quantity)"),
                    Arel.sql("MAX(inventories.reorder_level)"),
                    Arel.sql("MAX(inventories.reorder_quantity)")
                  )

      { count: scope.count.length, rows: rows.map { |row| low_stock_row(row) } }
    end

    def expiring_soon
      today = Time.zone.today
      scope = Inventory.joins(:item)
                       .where("inventories.remaining_quantity > 0")
                       .where(expiry_date: today..today + 30.days)
      rows = scope.order(:expiry_date, :id).limit(5)
                  .pluck("inventories.id", "items.id", "items.name", "inventories.expiry_date", "inventories.remaining_quantity")
      expired_count = Inventory.where("remaining_quantity > 0").where("expiry_date < ?", today).count

      {
        count: scope.count,
        expired_count: expired_count,
        rows: rows.map do |id, item_id, name, expiry_date, quantity|
          { id: id, item_id: item_id, name: name, expiry_date: expiry_date, quantity: quantity.to_d }
        end
      }
    end

    def dead_stock_data
      recent_sales = SaleItem.joins(:sale, product: :item)
                             .merge(Sale.not_cancelled.where(sold_at: (Time.zone.now - 60.days)..Time.zone.now))
                             .select("inventories.item_id")
                             .distinct
      scope = Inventory.joins("INNER JOIN items ON items.id = inventories.item_id")
                       .joins("LEFT JOIN (#{recent_sales.to_sql}) recent_sales ON recent_sales.item_id = items.id")
                       .where("recent_sales.item_id IS NULL")
                       .where("inventories.remaining_quantity > 0")
                       .group("items.id", "items.name")
                       .having("SUM(inventories.remaining_quantity) > 0")
      rows = scope.order(Arel.sql("SUM(inventories.remaining_quantity * inventories.unit_purchase_cost) DESC"))
                  .limit(5)
                  .pluck(
                    "items.id",
                    "items.name",
                    Arel.sql("SUM(inventories.remaining_quantity)"),
                    Arel.sql("SUM(inventories.remaining_quantity * inventories.unit_purchase_cost)")
                  )

      {
        count: scope.count.length,
        rows: rows.map do |id, name, quantity, value|
          { id: id, name: name, quantity: quantity.to_d, value: value.to_d }
        end
      }
    end

    def low_stock_row(row)
      id, name, quantity, reorder_level, reorder_quantity = row
      {
        id: id,
        name: name,
        quantity: quantity.to_d,
        reorder_level: reorder_level.to_d,
        reorder_quantity: reorder_quantity.to_d
      }
    end

    def warehouse_values
      rows = Warehouse.joins(:inventories)
                      .where("inventories.remaining_quantity > 0")
                      .group("warehouses.id", "warehouses.name")
                      .pluck("warehouses.name", Arel.sql("SUM(inventories.remaining_quantity * inventories.unit_purchase_cost)"))

      { has_data: rows.any?, data: rows.to_h { |name, value| [name.presence || "Unnamed warehouse", value.to_d] } }
    end
  end
end
