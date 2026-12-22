class ProjectsController < ApplicationController
  def show
    @project = Project.find(params[:id])
    @range = range
    @period = period
    etag_data = [@project, @range, @period]
    fresh_when(etag: etag_data, public: true)
  end

  def index
    scope = Project.with_repository.active
    scope = scope.keyword(params[:keyword]) if params[:keyword].present?
    scope = scope.owner(params[:owner]) if params[:owner].present?
    scope = scope.language(params[:language]) if params[:language].present?
    scope = params[:sort] == 'url' ? scope.order(:url) : scope.order(id: :desc)

    @pagy, @projects = pagy_countless(scope)
    fresh_when(etag: [request.fullpath, @projects, @pagy.next], public: true)
  end

  def lookup
    @project = Project.find_by(url: params[:url].downcase)
    if @project.nil?
      @project = Project.create(url: params[:url].downcase)
      @project.sync_async
    end
    redirect_to @project
  end

  def packages
    @project = Project.find(params[:id])
    @pagy, @packages = pagy(@project.packages.active.order_by_rankings)
  end

  def commits
    @project = Project.find(params[:id])
    @pagy, @commits = pagy(@project.commits.order('timestamp DESC'))
    fresh_when(@commits, public: true)
  end

  def releases
    @project = Project.find(params[:id])
    @pagy, @releases = pagy(@project.tags.displayable.order('published_at DESC'))
    fresh_when(@releases, public: true)
  end

  def issues
    @project = Project.find(params[:id])
    @pagy, @issues = pagy(@project.issues.order('created_at DESC'))
    fresh_when(@issues, public: true)
  end

  def advisories
    @project = Project.find(params[:id])
    @pagy, @advisories = pagy(@project.advisories.order('published_at DESC'))
    fresh_when(@advisories, public: true)
  end
end
