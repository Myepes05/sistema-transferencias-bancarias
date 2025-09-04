class TransferError < ApplicationRecord
  # Relaciones de la tabla
  belongs_to :transfer

  # Validaciones del modelo
  validates :error_message, presence: true
end
