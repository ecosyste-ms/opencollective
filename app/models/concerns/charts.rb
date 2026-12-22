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

    def top_chart_counts(counts)
      top = counts.min_by(10) { |label, count| [-count, label.to_s] }.to_h
      top['Others'] = counts.values.sum - top.values.sum if counts.size > top.size
      top
    end

    def issue_chart_data(scope, kind:, range:, start_date:, end_date:)
      start_date = start_date.presence || range.days.ago
      end_date = end_date.presence || Date.today

      scope = scope.created_after(start_date) if start_date.present?
      scope = scope.created_before(end_date) if end_date.present?

      case kind
      when 'issues_and_pull_requests_pie_by_project'
        data = top_chart_counts(scope.joins(:project).group('projects.url').count)
      when 'issues_and_pull_requests_pie_by_contributor'
        data = top_chart_counts(scope.group(:user).count)
      when 'contributor_roles_pie'
        data = top_chart_counts(scope.group(:author_association).count)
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
        data = top_chart_counts(scope.joins(:project).group('projects.url').count)
      when 'commit_authors_pie'
        data = top_chart_counts(scope.group(:author).count)
      when 'changes_pie'
        additions = scope.sum(:additions)
        deletions = scope.sum(:deletions)
        data = { 'Additions' => additions, 'Deletions' => deletions }
      end
      data
    end
  end
end
