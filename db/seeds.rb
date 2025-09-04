puts "Ejecutando semillas..."

# Crear usuarios de prueba
users = [
  { name: "Usuario 1", email: "email1@gmail.com" },
  { name: "Usuario 2", email: "email2@gmail.com" }
].map do |user_attrs|
  user = User.find_or_create_by!(name: user_attrs[:name]) do |u|
    u.email = user_attrs[:email]
  end
  if user.created_at == user.updated_at
    puts "Usuario creado: #{user.name} (#{user.email})"
  else
    puts "Usuario ya existía: #{user.name} (#{user.email})"
  end
  user
end

# Crear cuentas de prueba usando los usuarios creados
[
  { balance_cents: 100_000, currency: "USD", user: users[0] },
  { balance_cents: 50_000, currency: "USD", user: users[1] }
].each do |account_attrs|
  account = Account.find_or_create_by!(user_id: account_attrs[:user].id) do |a|
    a.balance_cents = account_attrs[:balance_cents]
    a.currency = account_attrs[:currency]
  end
  if account.created_at == account.updated_at
    puts "Cuenta creada para #{account_attrs[:user].name} con balance #{account.balance_cents / 100.0} #{account.currency}"
  else
    puts "Cuenta ya existía para #{account_attrs[:user].name}"
  end
end
