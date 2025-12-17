module HasPlutusEntry
  extend ActiveSupport::Concern

  included do
    has_many :plutus_entries,
             class_name: 'Plutus::Entry',
             as: :commercial_document,
             dependent: :destroy
  end
end
