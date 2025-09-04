# Decisiones de diseño:

## Elección de base de datos:
Se decidió utilizar PostgreSQL en lugar de SQLite como motor de base de datos.
La razón principal es que el ejercicio requiere manejar operaciones bancarias con atomicidad, integridad de datos y seguridad frente a condiciones de carrera (race conditions), gracias a que PostgreSQL soporta row-level locking, (SELECT ... FOR UPDATE), necesario para prevenir condiciones de carrera.
Asimismo, el uso de un motor de base de datos a menudo usado en entornos de producción, permite llevar a cabo un ejercicio escalable y más orientado a entornos reales de desarrollo.

## Elección de arquitectura, (uso de Service Objects, MVC):
En concordancia a con lo solicitado en la prueba, se desarrolla el endpoint ejecutando la lógica en un Service object, con el propósito de encapsular la lógica de negocio, como validaciones, débito/crédito de cuentas y registro de errores, de manera reutilizable y testeable.
Esto sigue un patrón de responsabilidad única, permitiendo que el controlador solo maneje la petición y la respuesta, y que el Service maneje la lógica y la interacción con la base de datos. Asimismo, esto permite y facilita agregar más funcionalidades a futuro con base a este patrón.

## Manejo de errores, transacciones y concurrencia:
- Siguiendo las indicaciones de la prueba, cada intento de transacción es registrado, aun si esta es fallida. Para controlar esto de manera escalable y detallada se crea un Service Object adicional llamado transfer_error_service.rb, el cual es llamado en el rescue de la operación principal del servicio de la transferencia. Este hace la inserción de la transferencia con status failed, y la inserción del detalle del error en una tabla hija de la transferencia fallida.

- Para la actualización del débito y crédito de las cuentas involucradas, y el registro de la transacción, se hace un ActiveRecord::Base.transaction, para que todas estas operaciones sean atómicas. Para esto también se hacen las validaciones dentro de la transacción y las operaciones en db con el signo !, de tal manera que si algo falla, lanza la excepción, se revierten todas las operaciones con el rollback y salta al rescue.

- Para la concurrencia se usó un pessimistic lock, el cual se hace antes de la validación de saldo de la cuenta de origen, garantizando la integridad de la transacción y permitiendo que en caso de presentarse múltiples transferencias al tiempo, se espere a que finalicen una a una y validando después.

## Consideraciones y Mejoras Futuras

- En la tabla accounts, el campo currency se implementó como string siguiendo la prueba. En una aplicación real y escalable, habría propuesto crear un modelo Currency con su propia tabla (almacenando symbol, name, rate, etc.) y usar una FK en accounts. Esto permitiría agregar más monedas fácilmente y almacenar información adicional por cada currency.

- En la prueba se sugirieron ciertos nombres para el servicio. En proyectos más grandes, habría seguido la convención de Rails y colocado el servicio dentro de un namespace correspondiente (app/services/transfers_service.rb) para mantener consistencia y claridad en la arquitectura

- Se creó un modelo relacional TransferError con FK a transfers para registrar el detalle de errores en transacciones fallidas. Esto permite almacenar información específica del fallo sin saturar la tabla transfers con campos nulos, manteniendo los datos limpios y optimizando la base de datos. Cada transferencia fallida tiene su propio registro en transfer_errors, mientras que las exitosas no ocupan espacio extra.

# Instalación, ejecución y pruebas de este proyecto
A continuación se explican los pasos a seguir para clonar y probar este proyecto.

## 1. Prerequisitos:
Se debe tener instalado previamente lo siguiente: 
-Ruby 3.3.x 
-Rails 7.2.x
-Bundler (se instala con Ruby normalmente)
-PostgreSQL (Se recomienda tener instalado el pgAdmin para revisar registros en db y mayor facilidad con usuario y pass)
-Insomnia, Postman u otro cliente REST de preferencia.

## 2. Clonar el repositorio:
```bash
git clone https://github.com/Myepes05/sistema-transferencias-bancarias.git
cd sistema-transferencias-bancarias
```

## Configurar config/database.yml:
Colocar las siguientes configuraciones en el database.yml del proyecto clonado:

```yaml
default: &default
  adapter: postgresql
  encoding: unicode
  host: localhost
  username: user
  password: pass
  pool: 5

development:
  <<: *default
  database: sistema_transferencias_bancarias_development

test:
  <<: *default
  database: sistema_transferencias_bancarias_test

production:
  <<: *default
  database: sistema_transferencias_bancarias_production
  username: sistema_transferencias_bancarias
  password: <%= ENV["SISTEMA_TRANSFERENCIAS_BANCARIAS_DATABASE_PASSWORD"] %>
```

Importante: En la configuración por default, se debe agregar en user y password el usuario y la contraseña propia de Postgres, (Se pueden crear estas credenciales través del pgAdmin, sino se puede crear por consola)

## 4. Instalación de dependencias:
correr el siguiente comando en la consola del proyecto para instalar las dependencias: `bundle install`

## 5. Creación de la base de datos:
Se debe correr los siguientes comandos en la consola del proyecto:
1. Para crear la base de datos:  `rails db:create`
2. Para correr las migraciones:  `rails db:migrate`
3. Para correr las semillas:  `rails db:seed`

Las semillas crean automáticamente dos usuarios y dos cuentas, las cuáles se usarán para la ejecución de pruebas.
Ahora, para ejecutar las pruebas de Rspec se deben correr las migraciones en la base de datos de prueba, para ello se debe ejecutar el siguiente comando: `rails db:migrate RAILS_ENV=test`

## 6. Ejecutar pruebas de Rspec:
Para ejecutar las pruebas de Rspec se pueden ejecutar los siguientes comandos:
- Para ejecutar todas las pruebas:  `bundle exec rspec`  
- Para ejecutar todas las pruebas con una salida más descriptiva:  `bundle exec rspec --format documentation`
- Para ejecutar solo las pruebas del servicio:  `bundle exec rspec spec/services/money_transfer_service_spec.rb`
- Para ejecutar solo las pruebas del request a la API:  `bundle exec rspec spec/requests/transfers_spec.rb`

## 7. Levantar servidor
Se debe correr el siguiente comando para levantar el servidor de Rails y usar la API: `rails s`

### 8. Probar la API:	
En el cliente REST elegido, (Insomnia, Postman, etc.) se hace una petición de tipo POST a la siguiente URL:
http://127.0.0.1:3000/api/v1/transfers 
El body admite un json con los siguientes valores:
```json
{
  "from_account_id": 1,
  "to_account_id": 2,
  "amount": 0.00
}
```
Con el cliente REST se hacen las pruebas necesarias, testeando las validaciones solicitadas para la prueba, el caso de éxito y el correcto débito y crédito de las cuentas.
El saldo de la cuenta 1 es de 100,000 centavos, el de la segunda es de 50,000 centavos. Para validar los cambios en los saldos se puede revisar el pgAdmin
