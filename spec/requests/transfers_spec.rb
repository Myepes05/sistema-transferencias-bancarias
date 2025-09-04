require 'rails_helper'
# Esta es la prueba de solicitud al endpoint, (request)
RSpec.describe "Transfers API", type: :request do
  let(:user) { User.create!(name: "user", email: "user@test.com") }
  let(:from_account) { Account.create!(user: user, currency: "USD", balance_cents: 10_000) } # $100.00
  let(:to_account) { Account.create!(user: user, currency: "USD", balance_cents: 5_000) } # $ 50.00

  # Validar transferencia exitosa
  it "crea una transferencia exitosa vía API" do
    post "/api/v1/transfers", params: {
      from_account_id: from_account.id,
      to_account_id: to_account.id,
      amount: 50
    }

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["success"]).to eq(true)
    expect(body["transfer"]["status"]).to eq("completed")
  end

  # Validar transferencia fallida
  it "crea una transferencia fallida vía API" do
    post "/api/v1/transfers", params: {
      from_account_id: from_account.id,
      to_account_id: to_account.id,
      amount: -50
    }

    expect(response).to have_http_status(:unprocessable_entity)
    body = JSON.parse(response.body)
    expect(body["success"]).to eq(false)
    expect(body["transfer"]["status"]).to eq("failed")
    expect(body["errors"]).to eq("El monto a transferir es un valor negativo o igual a cero")
  end
end
