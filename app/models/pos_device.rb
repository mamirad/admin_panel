class PosDevice < ApplicationRecord
  has_many :sales, dependent: :nullify

  validates :code, presence: true, uniqueness: true

  def self.next_code
    letters = ("A".."Z").to_a
    code = (letters + (letters.product(letters)).map { |a, b| a + b }).find do |candidate|
      !exists?(code: candidate)
    end
    code || "AA"
  end
end
