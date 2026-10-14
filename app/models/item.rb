class Item < ApplicationRecord
  belongs_to :category, optional: true
  has_many :inventories
  has_many :production_yield_rules_as_input, class_name: "ProductionYieldRule", foreign_key: :input_item_id, dependent: :destroy, inverse_of: :input_item
  has_many :production_yield_rules_as_output, class_name: "ProductionYieldRule", foreign_key: :output_item_id, dependent: :destroy, inverse_of: :output_item
  has_one_attached :image

  validate :validate_image

  enum :valuation_method, %i[fifo weighted_average lifo]
  enum :unit_of_measure, %i[pcs kg liter metter box bag cotton tube vial bottle set pair]
  enum :product_kind, %i[raw_material finished_good trading_good]
  enum :status, %i[active inactive]

  def fifo_inventory(with_positive_qty: true)
    if inventories.loaded?
      matching = inventories.select { |inventory| !with_positive_qty || inventory.remaining_quantity.to_d.positive? }
      return matching.min_by { |inventory| [inventory.transaction_date, inventory.id] }
    end

    query = with_positive_qty ? inventories.where('remaining_quantity > ?', 0) : inventories
    query = query.order(:transaction_date, :id)
    query.first
  end

  def effective_sale_cost(inventory = nil)
    return unit_sale_cost if unit_sale_cost.present?

    (inventory || fifo_inventory)&.unit_sale_cost
  end

  private

  def validate_image
    return unless image.attached?

    unless %w[image/png image/jpeg image/webp].include?(image.content_type)
      errors.add(:image, "must be a PNG, JPG, or WebP image")
    end
    errors.add(:image, "must be 5 MB or smaller") if image.blob.byte_size > 5.megabytes
  end
end
