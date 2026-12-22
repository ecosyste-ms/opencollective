class IndexTransactionsForFunderLookup < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :transactions, [:account, :transaction_type, :created_at],
              order: { created_at: :desc }, name: "index_transactions_for_funder_lookup", algorithm: :concurrently
  end
end
