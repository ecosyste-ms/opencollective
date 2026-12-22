class IndexProjectsByArchivedStatusAndSortOrder < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :projects, "(repository ->> 'archived'), ((repository ->> 'stargazers_count')::integer) DESC NULLS LAST",
              where: "repository IS NOT NULL", name: "index_projects_on_archived_and_stars", algorithm: :concurrently
    add_index :projects, "(repository ->> 'archived'), updated_at DESC",
              where: "repository IS NOT NULL", name: "index_projects_on_archived_and_updated_at", algorithm: :concurrently
  end
end
