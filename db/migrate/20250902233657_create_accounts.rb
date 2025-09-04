class CreateAccounts < ActiveRecord::Migration[7.2]
  def change
    create_table :accounts do |t|
      t.integer :balance_cents, null: false, default: 0
      t.string :currency, null: false
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
