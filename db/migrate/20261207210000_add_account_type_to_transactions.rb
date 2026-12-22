class AddAccountTypeToTransactions < ActiveRecord::Migration[8.1]
  def change
    add_column :transactions, :account_type, :string
  end
end
