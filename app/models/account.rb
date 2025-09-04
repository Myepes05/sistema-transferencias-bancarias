class Account < ApplicationRecord
  # Relaciones de la tabla
  belongs_to :user
  has_many :sent_transfers, class_name: "Transfer", foreign_key: "from_account_id", dependent: :nullify
  has_many :received_transfers, class_name: "Transfer", foreign_key: "to_account_id", dependent: :nullify

  # Validaciones del modelo
  validates :balance_cents, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true
end
