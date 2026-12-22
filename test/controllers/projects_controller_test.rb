require 'test_helper'

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  test 'index lists active projects newest first and keeps filters when switching to URL order' do
    collective = Collective.create!(slug: 'demo')
    repository = { 'archived' => false, 'language' => 'Ruby', 'owner' => 'demo', 'stargazers_count' => 10 }
    %w[alpha beta gamma].each do |name|
      collective.projects.create!(url: "https://github.com/demo/#{name}", repository: repository, keywords: ['cli'])
    end
    collective.projects.create!(url: 'https://github.com/demo/archived', repository: repository.merge('archived' => true), keywords: ['cli'])
    collective.projects.create!(url: 'https://github.com/demo/library', repository: repository, keywords: ['lib'])

    get projects_path, params: { per_page: 2, owner: 'demo', language: 'Ruby', keyword: 'cli' }
    assert_response :success
    assert_equal %w[github.com/demo/gamma github.com/demo/beta], css_select('.project h5 a').map(&:text)
    alphabetical = css_select('.dropdown-menu a').find { |a| a.text == 'Alphabetical' }
    get alphabetical['href']
    assert_equal %w[github.com/demo/alpha github.com/demo/beta], css_select('.project h5 a').map(&:text)

    get css_select('.page-item.next a').first['href']
    assert_equal ['github.com/demo/gamma'], css_select('.project h5 a').map(&:text)
    assert_select '.page-item.next.disabled'
    assert_select '.page-item.prev a[href]'
  end

  test 'index revalidates when another page becomes available' do
    collective = Collective.create!(slug: 'demo')
    repository = { 'archived' => false }
    older = collective.projects.create!(url: 'https://github.com/demo/old', repository: repository.merge('archived' => true))
    collective.projects.create!(url: 'https://github.com/demo/new', repository: repository)
    path = projects_path(per_page: 1)
    get path
    headers = { 'If-None-Match' => response.headers.fetch('ETag') }
    get path, headers: headers
    assert_response :not_modified

    older.update!(repository: repository)
    get path, headers: headers
    assert_response :success
    assert_select '.page-item.next a[href]'
  end

  test 'packages renders funding indicators when some packages have no metadata' do
    collective = Collective.create!(slug: 'funding-test', host: 'opensource')
    project = Project.create!(collective: collective, url: 'https://github.com/example/funding-project')
    [
      ['missing-metadata', {}],
      ['null-metadata', { 'metadata' => nil }],
      ['empty-metadata', { 'metadata' => {} }],
      ['funded-package', { 'metadata' => { 'funding' => 'https://example.com/sponsor' } }]
    ].each do |name, metadata|
      project.packages.create!(
        name: name,
        ecosystem: 'npm',
        metadata: {
          'registry_url' => "https://example.com/packages/#{name}",
          'versions_count' => 1
        }.merge(metadata)
      )
    end

    get packages_project_path(project)

    assert_response :success
    assert_select '.card', count: 4
    assert_select 'small[title="Accepts funding"]', count: 1
    assert_select '.card' do |cards|
      cards.each do |card|
        expected_count = card.text.include?('funded-package') ? 1 : 0
        assert_select card, 'small[title="Accepts funding"]', count: expected_count
      end
    end
  end
end
