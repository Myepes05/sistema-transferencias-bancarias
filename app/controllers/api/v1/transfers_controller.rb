class Api::V1::TransfersController < ActionController::API
    def create
      # Llama el servicio
      service = MoneyTransferService.new(transfer_params)

      if service.call
        # Transferencia exitosa
        render json: {
          success: true,
          transfer: service.result
        }, status: :created
      else
        # Transferencia fallida
        render json: {
          success: false,
          transfer: service.result,
          errors: service.errors
        }, status: :unprocessable_entity
      end
    end

    private

    def transfer_params
      # Solo aceptará los valores indicados
      # No se hace require(:transfer) para mantener la convención de nombre en el amount
      # Si se hiciera habria que usar amount_cents como param y normalizarlo a centavos despues, seria poco intuitivo
      params.permit(:from_account_id, :to_account_id, :amount)
    end
end
