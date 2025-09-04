class CreateTransfers < ActiveRecord::Migration[7.2]
  def change
    create_table :transfers do |t|
      # Los campos que se dejaron como nullable se hicieron de este modo
      # con el propósito de poder almacenar diferentes escenarios
      # de transferencias fallidas
      t.references :from_account, null: true, foreign_key: { to_table: :accounts }
      t.references :to_account, null: true,  foreign_key: { to_table: :accounts }
      t.integer :amount_cents, null: true
      t.string :status, null: false, default: "failed"

      t.timestamps
    end
  end
end
