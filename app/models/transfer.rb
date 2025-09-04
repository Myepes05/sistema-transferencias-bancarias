class Transfer < ApplicationRecord
  # Relaciones de la tabla
  belongs_to :from_account, class_name: "Account", optional: true
  belongs_to :to_account, class_name: "Account", optional: true

  # Validaciones del modelo
  validates :status, presence: true
end
