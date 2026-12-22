require 'test_helper'

class ApiProjectsTest < ActionDispatch::IntegrationTest
  setup do
    @collective = Collective.create!(slug: 'example', host: 'opensource')
    @project = @collective.projects.create!(url: 'https://github.com/example/demo', last_synced_at: 1.hour.ago)
    @other = Collective.create!(slug: 'other', host: 'another-host')
  end

  test 'collectives index filters by host and links to the collective and its projects' do
    get '/api/v1/collectives'
    assert_response :success
    assert_equal ['example'], response.parsed_body.pluck('slug')
    entry = response.parsed_body.first
    get entry.fetch('api_url')
    assert_response :success
    assert_equal @collective.id, response.parsed_body['id']

    @collective.projects.create!(url: 'https://github.com/example/pending')
    @other.projects.create!(url: 'https://github.com/other/demo', last_synced_at: 1.hour.ago)
    get entry.fetch('projects_url')
    assert_response :success
    assert_equal [@project.id], response.parsed_body.pluck('id')
  end

  test 'pagination counts only synced projects' do
    @other.projects.create!(url: 'https://github.com/other/demo', last_synced_at: 1.hour.ago)
    @collective.projects.create!(url: 'https://github.com/example/pending')
    get '/api/v1/projects', params: { per_page: 1, page: 2 }
    assert_response :success
    assert_equal '2', response.headers['Total-Count']
    assert_equal 1, response.parsed_body.size
    get '/api/v1/projects', params: { per_page: 1, page: 3 }
    assert_response :not_found
  end

  test 'lookup normalizes case and returns the same project as show' do
    get '/api/v1/projects/lookup', params: { url: 'https://github.com/Example/Demo' }
    assert_response :success
    project = response.parsed_body
    assert_equal @project.url, project['url']
    assert_equal @collective.slug, project.dig('collective', 'slug')
    get project.fetch('project_url')
    assert_response :success
    assert_equal project, response.parsed_body
  end

  test 'lookup rejects an unknown repository' do
    assert_raises(ActiveRecord::RecordNotFound) do
      get '/api/v1/projects/lookup', params: { url: 'https://github.com/example/missing' }
    end
  end

  test 'a nested project must belong to the requested collective' do
    get "/api/v1/collectives/example/projects/#{@project.id}"
    assert_response :success
    assert_equal @project.id, response.parsed_body['id']

    assert_raises(ActiveRecord::RecordNotFound) do
      get "/api/v1/collectives/other/projects/#{@project.id}"
    end
  end
end
