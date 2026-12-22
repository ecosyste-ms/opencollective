require 'test_helper'

class SyncProjectWorkerTest < ActiveSupport::TestCase
  setup do
    collective = Collective.create!(slug: 'demo')
    @project = collective.projects.create!(url: 'https://github.com/example/demo')
  end

  test 'sync follows a move and imports repository metadata and multiple pages of packages' do
    url = 'https://github.com/example/moved'
    stub_request(:get, @project.url).to_return(status: 301, headers: { 'Location' => url })
    stub_request(:get, url).to_return(status: 200)
    repo = { full_name: 'example/moved', host: { name: 'GitHub' }, topics: ['ruby', 'tools', 'ruby'] }
    stub_request(:get, 'https://repos.ecosyste.ms/api/v1/repositories/lookup')
      .with(query: { url: url }).to_return(body: repo.to_json)
    ping = stub_request(:get, 'https://repos.ecosyste.ms/api/v1/hosts/GitHub/repositories/example/moved/ping')
    existing = @project.packages.create!(name: 'demo', ecosystem: 'rubygems', metadata: { 'keywords' => [] })
    @project.packages.create!(name: 'unlisted', ecosystem: 'rubygems', metadata: {})
    %w[demo demo-cli].each_with_index do |name, index|
      package = { name: name, ecosystem: 'rubygems', purl: "pkg:gem/#{name}", registry: { name: 'rubygems.org' },
                  downloads: 42, repo_metadata: repo }
      stub_request(:get, 'https://packages.ecosyste.ms/api/v1/packages/lookup')
        .with(query: { repository_url: url, page: index + 1 }).to_return(body: [package].to_json)
      stub_request(:get, "https://packages.ecosyste.ms/api/v1/registries/rubygems.org/packages/#{name}/ping")
    end
    stub_request(:get, 'https://packages.ecosyste.ms/api/v1/packages/lookup')
      .with(query: { repository_url: url, page: 3 }).to_return(body: '[]')

    SyncProjectWorker.new.perform(@project.id)

    assert_equal url, @project.reload.url
    assert_equal 'example/moved', @project.repository['full_name']
    assert_equal %w[ruby tools], @project.keywords
    assert_equal %w[pkg:gem/demo pkg:gem/demo-cli], @project.packages.order(:name).pluck(:purl).compact
    assert_equal 42, existing.reload.metadata['downloads']
    refute existing.metadata.key?('repo_metadata')
    assert_predicate @project.last_synced_at, :present?
    assert_requested ping
    assert_requested :get, "https://packages.ecosyste.ms/api/v1/registries/rubygems.org/packages/demo/ping"
    assert_requested :get, "https://packages.ecosyste.ms/api/v1/registries/rubygems.org/packages/demo-cli/ping"
  end

  test 'a recently synced project skips network requests' do
    @project.update!(last_synced_at: 1.hour.ago)
    previous = @project.reload.last_synced_at

    SyncProjectWorker.new.perform(@project.id)

    assert_equal previous, @project.reload.last_synced_at
    assert_not_requested :get, @project.url
  end
end
