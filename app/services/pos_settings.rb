class PosSettings
  DEFAULTS = {
    'prices_include_tax' => false,
    'default_tax_rate' => 0,
    'max_cashier_discount_percent' => 10,
    'coupon_stackable_with_promotions' => true,
    'allow_coupons_offline' => false,
    'price_drift_tolerance_percent' => 0,
    'clock_skew_warning_minutes' => 5,
    'synced_sales_retention_days' => 7,
    'shop_name' => '',
    'shop_address' => '',
    'shop_phone' => '',
    'tax_registration_no' => ''
  }.freeze

  def self.fetch(key, fallback = nil)
    value = PosSetting.find_by(key: key.to_s)&.value
    return fallback if value.nil?

    parse(value, fallback)
  end

  def self.all
    DEFAULTS.transform_values do |default|
      fetch(default_key_for(default), default)
    end
  end

  def self.ensure_defaults!
    DEFAULTS.each do |key, default|
      PosSetting.find_or_create_by!(key: key) do |record|
        record.value = default.to_s
      end
    end
  end

  private_class_method def self.parse(value, fallback)
    return fallback if value.nil?

    case value
    when 'true'
      true
    when 'false'
      false
    when /\A-?\d+(\.\d+)?\z/
      value.to_d
    else
      value
    end
  end

  private_class_method def self.default_key_for(default)
    DEFAULTS.key(default) || default.to_s
  end
end
