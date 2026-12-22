require 'test_helper'

class ChartsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @collective = Collective.create!(slug: 'demo', host: 'opensource')
    @project = @collective.projects.create!(url: 'https://github.com/example/demo')
    @other = Collective.create!(slug: 'other', host: 'opensource')
    @other_project = @other.projects.create!(url: 'https://github.com/example/other')
    @date = Date.new(2025, 4, 10)
  end

  def chart(path, kind, **filters)
    get path, params: filters.merge(chart: kind, start_date: '2025-04-01', end_date: '2025-05-01')
    assert_response :success
    response.parsed_body
  end

  test 'financial charts sum net amounts without host fees or unrelated transactions' do
    credit = { transaction_type: 'CREDIT', transaction_kind: 'CONTRIBUTION', account: 'alice',
               amount: 25, net_amount: 22, created_at: @date }
    @collective.transactions.create!(credit.merge(uuid: 'a'))
    @collective.transactions.create!(credit.merge(uuid: 'b'))
    @collective.transactions.create!(credit.merge(uuid: 'c', transaction_kind: 'HOST_FEE'))
    @collective.transactions.create!(credit.merge(uuid: 'd', created_at: @date - 1.month))
    @other.transactions.create!(credit.merge(uuid: 'e'))
    @collective.transactions.create!(uuid: 'f', transaction_type: 'DEBIT', transaction_kind: 'EXPENSE',
                                     net_amount: -15, account: 'bob', created_at: @date)

    filters = { collective_slugs: 'demo' }
    assert_equal({ 'alice' => 44 }, chart('/charts/transactions', 'donor_pie', **filters))
    assert_equal({ 'bob' => -15 }, chart('/charts/transactions', 'spenders_pie', **filters))
    assert_equal({ 'CONTRIBUTION' => 44, 'EXPENSE' => -15 },
                 chart('/charts/transactions', 'transaction_kind_pie', **filters))
  end

  test 'donors outside the top ten are combined into Others' do
    12.times do |i|
      @collective.transactions.create!(uuid: "credit-#{i}", transaction_type: 'CREDIT',
                                      transaction_kind: 'CONTRIBUTION', account: "donor-#{i}",
                                      net_amount: i + 1, created_at: @date)
    end

    data = chart('/charts/transactions', 'donor_pie', collective_slugs: 'demo')
    assert_equal 11, data.size
    assert_equal 3, data['Others']
    assert_equal 12, data['donor-11']
  end

  test 'issue charts count issues and pull requests for the selected project' do
    issue = { user: 'alice', author_association: 'MEMBER', created_at: @date }
    @project.issues.create!(issue.merge(pull_request: false))
    @project.issues.create!(issue.merge(pull_request: true))
    @project.issues.create!(issue.merge(created_at: @date + 1.month))
    @other_project.issues.create!(issue)

    filters = { project_ids: @project.id }
    assert_equal({ @project.url => 2 }, chart('/charts/issues', 'issues_and_pull_requests_pie_by_project', **filters))
    assert_equal({ 'alice' => 2 }, chart('/charts/issues', 'issues_and_pull_requests_pie_by_contributor', **filters))
    assert_equal({ 'MEMBER' => 2 }, chart('/charts/issues', 'contributor_roles_pie', **filters))
  end

  test 'the ten most active contributors are selected before grouping the rest' do
    12.times do |i|
      (i + 1).times do
        @project.issues.create!(user: "user-#{i}", created_at: @date)
        @project.commits.create!(author: "user-#{i}", timestamp: @date)
      end
    end

    expected = (2..11).to_h { |i| ["user-#{i}", i + 1] }.merge('Others' => 3)
    assert_equal expected, chart('/charts/issues', 'issues_and_pull_requests_pie_by_contributor', project_ids: @project.id)
    assert_equal expected, chart('/charts/commits', 'commit_authors_pie', project_ids: @project.id)
  end

  test 'commit charts use commit timestamps and restrict projects by collective' do
    commit = { author: 'alice', timestamp: @date, additions: 20, deletions: 8 }
    @project.commits.create!(commit)
    @project.commits.create!(commit.merge(timestamp: @date - 1.month))
    @other_project.commits.create!(commit)

    filters = { collective_slugs: 'demo' }
    assert_equal({ @project.url => 1 }, chart('/charts/commits', 'project_commits_pie', **filters))
    assert_equal({ 'alice' => 1 }, chart('/charts/commits', 'commit_authors_pie', **filters))
    assert_equal({ 'Additions' => 20, 'Deletions' => 8 }, chart('/charts/commits', 'changes_pie', **filters))
  end
end
