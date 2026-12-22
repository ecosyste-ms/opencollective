module Charts
  extend ActiveSupport::Concern

  class_methods do

    def transaction_chart_data(scope, kind:, range:, start_date:, end_date:)
      start_date = start_date.presence || range.days.ago
      end_date = end_date.presence || Date.today

      scope = scope.created_after(start_date) if start_date.present?
      scope = scope.created_before(end_date) if end_date.present?

      scope = scope.not_host_fees

      case kind
      when 'donor_pie'
        limit = 10
        all = scope.donations.group(:account).sum(:net_amount).sort_by{|k,v| -v}.to_h
        top = all.first(limit).to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'spenders_pie'
        limit = 10
        all = scope.expenses.group(:account).sum(:net_amount).sort_by{|k,v| v}.to_h
        top = all.first(limit).to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'expenses_pie'
        limit = 10
        all = scope.expenses.group(:transaction_expense_type).sum(:net_amount).sort_by{|k,v| v}.to_h
        top = all.first(limit).to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'transaction_kind_pie'
        limit = 10
        all = scope.group(:transaction_kind).sum(:net_amount).sort_by{|k,v| -v}.to_h
        top = all.first(limit).to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      end
      data
    end

    def issue_chart_data(scope, kind:, range:, start_date:, end_date:)
      start_date = start_date.presence || range.days.ago
      end_date = end_date.presence || Date.today

      scope = scope.created_after(start_date) if start_date.present?
      scope = scope.created_before(end_date) if end_date.present?

      case kind
      when 'issues_and_pull_requests_pie_by_project'
        limit = 10
        all = scope.joins(:project).group('projects.url').count
        top = all.first(limit).sort_by{|k,v| -v}.to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'issues_and_pull_requests_pie_by_contributor'
        limit = 10
        all = scope.group(:user).count
        top = all.first(limit).sort_by{|k,v| -v}.to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'contributor_roles_pie'
        limit = 10
        all = scope.group(:author_association).count
        top = all.first(limit).sort_by{|k,v| -v}.to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      end
      data
    end

    def commit_chart_data(scope, kind:, range:, start_date:, end_date:)
      start_date = start_date.presence || range.days.ago
      end_date = end_date.presence || Date.today

      scope = scope.created_after(start_date) if start_date.present?
      scope = scope.created_before(end_date) if end_date.present?

      case kind
      when 'project_commits_pie'
        limit = 10
        all = scope.joins(:project).group('projects.url').count
        top = all.first(limit).sort_by{|k,v| -v}.to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'commit_authors_pie'
        limit = 10
        all = scope.group(:author).count
        top = all.first(limit).sort_by{|k,v| -v}.to_h
        if all.length > limit
          others = all.except(*top.keys).values.sum
          data = top.merge({'Others' => others})
        else
          data = top
        end
      when 'changes_pie'
        additions = scope.sum(:additions)
        deletions = scope.sum(:deletions)
        data = { 'Additions' => additions, 'Deletions' => deletions }
      end
      data
    end
  end
end
