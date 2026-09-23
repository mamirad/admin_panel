class PosSetting < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  def self.value_for(key, default = nil)
    record = find_by(key: key.to_s)
    return default if record.nil? || record.value.nil?

    value = record.value
    case value
    when 'true'
      true
    when 'false'
      false
    when /\A\d+\.?\d+\z/
      value.to_d
    else
      value
    end
  end

  def self.set(key, value)
    record = find_or_initialize_by(key: key.to_s)
    record.value = value.to_s
    record.save!
  end
end
