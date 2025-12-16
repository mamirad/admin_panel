module HasPlutusEntry
  extend ActiveSupport::Concern

  included do
    has_one :plutus_entry,
            class_name: 'Plutus::Entry',
            as: :commercial_document,
            dependent: :destroy
  end
end
