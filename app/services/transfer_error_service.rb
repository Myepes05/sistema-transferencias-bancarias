class TransferErrorService
  def initialize(from_account:, to_account:, amount:, message:)
    @from_account = from_account
    @to_account = to_account
    @amount = amount
    @message = message
  end

  def record
    begin
      ActiveRecord::Base.transaction do
        # Se crea el registro de la transacción con status "failed"
        # Sin hacer débito ni crédito de ninguna cuenta
        transfer = Transfer.create!(
          from_account_id: @from_account&.id,
          to_account_id: @to_account&.id,
          amount_cents: @amount,
          status: "failed"
        )

        # Se hace el registro en la tabla hija con el detalle del error en esta transacción
        TransferError.create!(
          transfer_id: transfer.id,
          error_message: @message
        )

        transfer
      end
    rescue StandardError => e
      # Captura errores inesperados durante la inserción de los registros de la transacción fallida
      Rails.logger.error("Error al registrar transferencia fallida: #{e.message}")
      nil
    end
  end
end
