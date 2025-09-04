require 'rails_helper'

RSpec.describe MoneyTransferService, type: :service do
  let(:user) { User.create!(name: "user", email: "user@test.com") }
  let(:from_account) { Account.create!(user: user, currency: "USD", balance_cents: 10_000) } # $100.00
  let(:to_account)   { Account.create!(user: user, currency: "USD", balance_cents: 5_000) }  # $50.00

  # Validar caso de una transferencia exitosa
  context "cuando la transferencia es exitosa" do
    it "transfiere fondos y crea una transferencia con estado 'completed'" do
      service = MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: to_account.id,
        amount: 50
      )

      result = service.call

      expect(result).to eq(true)
      expect(service.errors).to be_nil
      expect(service.result.status).to eq("completed")

      # Validar saldos
      expect(from_account.reload.balance_cents).to eq(10_000 - 5_000) # 100 - 50
      expect(to_account.reload.balance_cents).to eq(5_000 + 5_000)   # 50 + 50
    end
  end

  # Validar que no se ejecute transferencia si la cuenta
  # de origen no existe
  context "cuando la cuenta origen no existe" do
    it "falla y registra error" do
      service = MoneyTransferService.new(
        from_account_id: 999, # id inexistente
        to_account_id: to_account.id,
        amount: 50
      )

      result = service.call

      expect(result).to eq(false)
      expect(service.errors).to eq("La cuenta de origen no existe")
      expect(service.result.status).to eq("failed")
    end
  end

  # Validar que no se ejecute transferencia si la cuenta
  # de destino no existe
  context "cuando la cuenta destino no existe" do
    it "falla y registra error" do
      service = MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: 999, # inexistente
        amount: 50
      )

      result = service.call

      expect(result).to eq(false)
      expect(service.errors).to eq("La cuenta de destino no existe")
      expect(service.result.status).to eq("failed")
    end
  end

  # Validar que no se ejecute transferencia si la cuenta
  # de origen y destino son iguales
  context "cuando ambas cuentas son iguales" do
    it "falla y registra error" do
      service = MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: from_account.id,
        amount: 50
      )

      result = service.call

      expect(result).to eq(false)
      expect(service.errors).to eq("La cuenta de origen y destino son iguales")
      expect(service.result.status).to eq("failed")
    end
  end

  # Validar que no se ejecute transferencia si la cuenta
  # no posee fondos suficientes
  context "cuando los fondos son insuficientes" do
    it "falla y registra error" do
      service = MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: to_account.id,
        amount: 999_999 # Un monto mayor del disponible en la cuenta de origen
      )

      result = service.call

      expect(result).to eq(false)
      expect(service.errors).to eq("Saldo insuficiente en la cuenta de origen")
      expect(service.result.status).to eq("failed")
    end
  end

  # Validar que no se ejecute transferencia si el monto
  # no es un número positivo
  context "cuando el monto es cero o negativo" do
    it "falla con monto igual a cero" do
      service = MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: to_account.id,
        amount: 0
      )

      result = service.call

      expect(result).to eq(false)
      expect(service.errors).to eq("El monto a transferir es un valor negativo o igual a cero")
    end

    it "falla con monto negativo" do
      service = MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: to_account.id,
        amount: -100
      )

      result = service.call

      expect(result).to eq(false)
      expect(service.errors).to eq("El monto a transferir es un valor negativo o igual a cero")
    end
  end

  # Validar condiciones de carrera
  context "cuando hay transferencias simultáneas (condición de carrera)" do
  it "no permite que el saldo quede negativo y falla una de las transferencias" do
    # Ajustar el saldo inicial de la cuenta de origen
    from_account.update!(balance_cents: 10_000) # $100
    to_account.update!(balance_cents: 5_000)    # $50

    transfer_amount = 80 # cada hilo intenta transferir $80

    # Hilo 1
    thread1 = Thread.new do
      MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: to_account.id,
        amount: transfer_amount
      ).call
    end

    # Hilo 2
    thread2 = Thread.new do
      MoneyTransferService.new(
        from_account_id: from_account.id,
        to_account_id: to_account.id,
        amount: transfer_amount
      ).call
    end

    # Esperamos que terminen los hilos
    thread1.join
    thread2.join

    from_account.reload
    to_account.reload

    # Validar que la cuenta origen nunca quede con saldo negativo
    expect(from_account.balance_cents).to be >= 0

    # Validar que el débito de la cuenta de origen sea correcto
    expect(from_account.balance_cents).to eq(2_000) # 100 - 80

    # Validar que al menos una transferencia haya fallado
    transfers = Transfer.where(from_account_id: from_account.id)
    failed_transfers = transfers.select { |t| t.status == "failed" }
    expect(failed_transfers.size).to be >= 1
  end
end
end
