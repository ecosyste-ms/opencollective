require 'test_helper'

class CollectivesControllerTest < ActionDispatch::IntegrationTest
  test 'transactions render transaction and counterpart account types' do
    collective = Collective.create!(slug: 'test-collective', host: 'opensource')
    Transaction.create!(
      collective: collective,
      uuid: 'tx-1',
      account: 'upstream',
      account_type: 'USER',
      amount: -10.0,
      net_amount: -9.0,
      currency: 'USD',
      transaction_type: 'DEBIT',
      transaction_kind: 'EXPENSE',
      transaction_expense_type: 'INVOICE'
    )

    get '/collectives/test-collective/transactions'

    assert_response :success
    assert_match 'Expense - Invoice', response.body
    assert_match 'upstream (User)', response.body
  end
end
