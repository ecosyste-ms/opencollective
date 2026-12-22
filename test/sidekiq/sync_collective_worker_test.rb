require 'test_helper'

class SyncCollectiveWorkerTest < ActiveSupport::TestCase
  setup do
    @collective = Collective.create!(slug: 'demo')
    @endpoint = %r{\Ahttps://opencollective\.com/api/graphql/v2\?}
    account = { id: 'abc', type: 'ORGANIZATION', name: 'Demo', currency: 'USD' }
    stub_request(:post, @endpoint).with do |request|
      JSON.parse(request.body)['query'].include?('account(slug: "demo")')
    end.to_return(body: { data: { account: account } }.to_json)
  end

  def stub_page(offset, nodes, total)
    stub_request(:post, @endpoint).with do |request|
      JSON.parse(request.body)['variables'] == {
        'account' => { 'slug' => 'demo' }, 'limit' => 1000, 'offset' => offset
      }
    end.to_return(body: { data: { transactions: { totalCount: total, nodes: nodes } } }.to_json)
  end

  def credit
    { uuid: 'payment', type: 'CREDIT', kind: 'CONTRIBUTION', createdAt: '2025-04-01T12:00:00Z',
      fromAccount: { slug: 'donor' }, toAccount: { slug: 'demo' },
      amount: { value: 10, currency: 'USD' }, netAmount: { value: 9 } }
  end

  test 'sync imports both pages and uses the counterparty and net amount for each transaction' do
    credits = 1000.times.map { |i| credit.merge(uuid: "payment-#{i}") }
    debit = credit.merge(uuid: 'expense', type: 'DEBIT', kind: 'EXPENSE', expense: { type: 'INVOICE' },
                         fromAccount: { slug: 'demo' }, toAccount: { slug: 'vendor' },
                         amount: { value: -50, currency: 'USD' }, netAmount: { value: -50 })
    first_page = stub_page(0, credits, 1001)
    second_page = stub_page(1000, [debit], 1001)

    capture_io { SyncCollectiveWorker.new.perform(@collective.id) }

    assert_requested first_page, times: 1
    assert_requested second_page, times: 1
    assert_equal 'Demo', @collective.reload.name
    assert_equal 1001, @collective.transactions.count
    assert_equal 'donor', @collective.transactions.find_by!(uuid: 'payment-0').account
    expense = @collective.transactions.find_by!(uuid: 'expense')
    assert_equal 'vendor', expense.account
    assert_equal 'INVOICE', expense.transaction_expense_type
    assert_equal 9000, @collective.total_donations
    assert_equal 8950, @collective.balance
  end

  test 'resync updates a corrected transaction without counting it twice' do
    @collective.transactions.create!(uuid: 'payment', net_amount: 7, transaction_type: 'CREDIT')
    stub_page(0, [credit], 1)

    capture_io { SyncCollectiveWorker.new.perform(@collective.id) }

    assert_equal 9, @collective.reload.balance
    assert_equal 9, @collective.transactions.sole.net_amount
  end
end
