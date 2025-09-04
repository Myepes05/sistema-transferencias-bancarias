class User < ApplicationRecord
  # Relaciones de la tabla
  has_many :accounts, dependent: :destroy

  # Validaciones del modelo
  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
end
