class CreateTransferErrors < ActiveRecord::Migration[7.2]
  def change
    create_table :transfer_errors do |t|
      t.references :transfer, null: false, foreign_key: true
      t.string :error_message, null: false

      t.timestamps
    end
  end
end
