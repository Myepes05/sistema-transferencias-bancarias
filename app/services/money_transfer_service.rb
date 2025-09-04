class MoneyTransferService
  attr_reader :errors, :result

  def initialize(params)
    @params = params
    @errors = nil
    @result = nil
  end

  def call
    # Buscar cuentas, si no encuentra ninguna se envia nil al rescue, para guardar la fk account_id como nil
    # En caso contrario fallaria la inserción de una transaccion fallida,
    # puesto que no permite ingresar una fk de una cuenta que no existe
    from_account = Account.find_by(id: @params[:from_account_id])
    to_account = Account.find_by(id: @params[:to_account_id])

    # Convertir monto ingresado a centavos
    raw_amount = @params[:amount]
    amount_cents = raw_amount.present? && raw_amount =~ /\A\d+(\.\d{1,2})?\z/ ? (raw_amount.to_f * 100).to_i : nil

    begin
      ActiveRecord::Base.transaction do
        # Validaciones
        unless from_account
          raise StandardError, "La cuenta de origen no existe"
        end

        unless to_account
          raise StandardError, "La cuenta de destino no existe"
        end

        unless raw_amount
          raise StandardError, "No se ingresó un monto"
        end

        unless raw_amount =~ /\A\d+(\.\d{1,2})?\z/
          raise StandardError, "Se ingresó un monto inválido"
        end

        unless from_account != to_account
          raise StandardError, "La cuenta de origen y destino son iguales"
        end

        if amount_cents <= 0
          raise StandardError, "El monto a transferir es un valor negativo o igual a cero"
        end

        # Habiendo validado que existen las cuentas, hace un pessimistic lock para evitar condiciones de carrera
        # El saldo se valida despues de hacer lock, para garantizar la integridad de la validación
        from_account = Account.lock.find(@params[:from_account_id])
        to_account   = Account.lock.find(@params[:to_account_id])

        if from_account.balance_cents < amount_cents
          raise StandardError, "Saldo insuficiente en la cuenta de origen"
        end

        # Realizar el débito y crédito si pasa las validaciones
        from_account.update!(balance_cents: from_account.balance_cents - amount_cents)
        to_account.update!(balance_cents: to_account.balance_cents + amount_cents)

        # Guardar transferencia exitosa
        @result = Transfer.create!(
          from_account_id: from_account.id,
          to_account_id: to_account.id,
          amount_cents: amount_cents,
          status: "completed"
        )
      end

      true
    rescue StandardError => e
      @errors = e.message
      # Se debe registrar cada transacción aún si falla, se hace manejo de esto en TransferErrorService
      # Los objetos pueden ser nil si las cuentas no existen
      # esto es intencional para registrar intentos con cuentas inexistentes
      error_service = TransferErrorService.new(
        from_account: from_account,
        to_account: to_account,
        amount: amount_cents,
        message: @errors
      )

      @result = error_service.record
      false
    end
  end
end
