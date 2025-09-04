# Crear usuarios de prueba
users = [
  { name: "Usuario 1", email: "email1@gmail.com" },
  { name: "Usuario 2", email: "email2@gmail.com" }
].map do |user_attrs|
  User.find_or_create_by!(name: user_attrs[:name]) do |user|
    user.email = user_attrs[:email]
  end
end

# Crear cuentas de prueba usando los usuarios creados
[
  { balance_cents: 100_000, currency: "USD", user: users[0] },
  { balance_cents: 50_000, currency: "USD", user: users[1] }
].each do |account_attrs|
  Account.find_or_create_by!(user_id: account_attrs[:user].id) do |account|
    account.balance_cents = account_attrs[:balance_cents]
    account.currency = account_attrs[:currency]
  end
end
