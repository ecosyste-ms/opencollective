require "test_helper"

class TransactionTest < ActiveSupport::TestCase
  test 'type_summary humanizes transaction and expense types' do
    transaction = Transaction.new(transaction_kind: 'EXPENSE', transaction_expense_type: 'INVOICE')

    assert_equal 'Expense - Invoice', transaction.type_summary
  end

  test 'account_with_type includes the counterpart account type when known' do
    assert_equal 'acme (Organization)', Transaction.new(account: 'acme', account_type: 'ORGANIZATION').account_with_type
    assert_equal 'acme', Transaction.new(account: 'acme').account_with_type
  end

  test 'sync_transactions stores transaction kinds and counterpart account types' do
    collective = Collective.create!(slug: 'transaction-sync', host: 'opensource')
    response = {
      'data' => {
        'transactions' => {
          'totalCount' => 2,
          'nodes' => [
            {
              'uuid' => 'credit-1',
              'amount' => { 'value' => 10.0, 'currency' => 'USD' },
              'netAmount' => { 'value' => 9.0, 'currency' => 'USD' },
              'type' => 'CREDIT',
              'kind' => 'CONTRIBUTION',
              'expense' => nil,
              'fromAccount' => { 'slug' => 'acme', 'type' => 'ORGANIZATION' },
              'toAccount' => { 'slug' => 'transaction-sync', 'type' => 'COLLECTIVE' },
              'createdAt' => '2026-01-02T00:00:00Z',
              'description' => 'Sponsorship'
            },
            {
              'uuid' => 'debit-1',
              'amount' => { 'value' => -5.0, 'currency' => 'USD' },
              'netAmount' => { 'value' => -4.5, 'currency' => 'USD' },
              'type' => 'DEBIT',
              'kind' => 'EXPENSE',
              'expense' => { 'type' => 'INVOICE' },
              'fromAccount' => { 'slug' => 'transaction-sync', 'type' => 'COLLECTIVE' },
              'toAccount' => { 'slug' => 'upstream', 'type' => 'USER' },
              'createdAt' => '2026-01-03T00:00:00Z',
              'description' => 'Maintenance'
            }
          ]
        }
      }
    }
    collective.stubs(:fetch_transactions_from_graphql).returns(response)

    collective.sync_transactions

    credit = Transaction.find_by!(uuid: 'credit-1')
    assert_equal 'acme', credit.account
    assert_equal 'ORGANIZATION', credit.account_type
    assert_equal 'Contribution', credit.type_summary

    debit = Transaction.find_by!(uuid: 'debit-1')
    assert_equal 'upstream', debit.account
    assert_equal 'USER', debit.account_type
    assert_equal 'Expense - Invoice', debit.type_summary
  end
end
