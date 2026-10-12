module Dashboard
  class Operations
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "operations", period.cache_key], expires_in: 60.seconds) do
        {
          needs_review: needs_review,
          cancellations: cancellations,
          sync_health: sync_health,
          pending_transfers: pending_transfers
        }
      end
    end

    private

    attr_reader :period

    def needs_review
      Sale.not_cancelled.where(needs_review: true).count
    end

    def cancellations
      scope = Sale.where(status: :cancelled, cancelled_at: period.range)
      reasons = scope.group(Arel.sql("COALESCE(NULLIF(cancel_reason, ''), 'Unspecified')"))
                     .order(Arel.sql("COUNT(*) DESC"))
                     .limit(3)
                     .count

      { count: scope.count, reasons: reasons }
    end

    def sync_health
      cutoff = Time.zone.now - 24.hours
      devices = PosDevice.where(last_sync_at: nil)
                         .or(PosDevice.where(last_sync_at: ..cutoff))
                         .or(PosDevice.where("pending_count > 0"))
                         .order(:name, :id)
                         .pluck(:name, :last_seen_at, :last_sync_at, :pending_count)

      devices.map do |name, last_seen_at, last_sync_at, pending_count|
        { name: name.presence || "Unnamed device", last_seen_at: last_seen_at, last_sync_at: last_sync_at, pending_count: pending_count }
      end
    end

    def pending_transfers
      scope = InventoryTransfer.where(status: :pending)
      rows = scope.joins(
        "INNER JOIN warehouses source_warehouses ON source_warehouses.id = inventory_transfers.source_warehouse_id " \
        "INNER JOIN warehouses destination_warehouses ON destination_warehouses.id = inventory_transfers.destination_warehouse_id"
      ).order(transfer_date: :desc, id: :desc)
       .limit(5)
       .pluck(
         "inventory_transfers.id",
         "inventory_transfers.reference_no",
         "source_warehouses.name",
         "destination_warehouses.name",
         "inventory_transfers.quantity",
         "inventory_transfers.transfer_date"
       )

      {
        count: scope.count,
        rows: rows.map do |id, reference, source, destination, quantity, date|
          {
            id: id,
            reference: reference.presence || "Transfer ##{id}",
            source: source,
            destination: destination,
            quantity: quantity.to_d,
            date: date
          }
        end
      }
    end
  end
end
