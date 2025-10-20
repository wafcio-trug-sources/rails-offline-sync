class Task < ApplicationRecord
  belongs_to :project

  scope :changed_since, ->(time) do
    updated = where("updated_at > ?", time)
    deleted = where("deleted_at > ?", time)
    updated.or(deleted)
  end

  scope :created_since, ->(time) do
    where("created_at > ?", time)
      .active
  end

  scope :updated_since, ->(time) do
    where("updated_at > ?", time)
      .where("created_at <= ?", time)
      .active
  end

  scope :deleted_since, ->(time) do
    where("deleted_at > ?", time)
  end

  scope :active, -> { where(deleted_at: nil) }
end
