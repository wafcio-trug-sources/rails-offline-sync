class CreateTasks < ActiveRecord::Migration[8.0]
  def change
    create_table :tasks do |t|
      t.references :project_id, null: false
      t.string :name, null: false
      t.datetime :deleted_at

      t.timestamps
    end
  end
end
