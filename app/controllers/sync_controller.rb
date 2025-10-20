class SyncController < ApplicationController
  skip_before_action :verify_authenticity_token

  # GET /sync/pull
  def pull
    since = params[:since].to_i || 0
    time_since = Time.at(since)

    render json: {
      projects: {
        created: Project.created_since(time_since),
        updated: Project.updated_since(time_since),
        deleted: Project.deleted_since(time_since).pluck(:id)
      },
      tasks: {
        created: Task.created_since(time_since),
        updated: Task.updated_since(time_since),
        deleted: Task.deleted_since(time_since).pluck(:id)
      },
      server_time: Time.now.to_i
    }
  end

  # POST /sync/push
  def push
    ActiveRecord::Base.transaction do
      errors = {}

      [ Project, Task ].each do |klass|
        klass_sym = klass.to_s.pluralize.underscore.to_sym
        next unless push_params[klass_sym]

        model_errors = sync_model_changes(klass, push_params[klass_sym])
        errors[klass_sym] = model_errors if model_errors.any?
      end

      if errors.any?
        render json: { status: "error", errors: errors }, status: :unprocessable_entity
        raise ActiveRecord::Rollback
      else
        render json: { status: "ok", server_time: Time.now.to_i }
      end
    end
  end

  private

  def push_params
    params.require(:changes).permit(
      projects: [
        created: [ :id, :name, :is_favorite, :deleted_at ],
        updated: [ :id, :name, :is_favorite, :deleted_at ],
        deleted: []
      ],
      tasks: [
        created: [ :id, :project_id, :name, :deleted_at ],
        updated: [ :id, :project_id, :name, :deleted_at ],
        deleted: []
      ]
    )
  end

  def sync_model_changes(model_class, changes)
    errors = {}

    changes[:created]&.each do |attrs|
      record = model_class.find_or_initialize_by(id: attrs[:id])
      record.assign_attributes(attrs.except(:id))

      unless record.save
        errors[attrs[:id]] = record.errors.messages
      end
    end

    changes[:updated]&.each do |attrs|
      record = model_class.find_by(id: attrs[:id])
      next unless record

      unless record.update(attrs.except(:id))
        errors[attrs[:id]] = record.errors.messages
      end
    end

    changes[:deleted]&.each do |id|
      record = model_class.find_by(id: id)
      next unless record

      unless record.update(deleted_at: Time.current)
        errors[id] = record.errors.messages
      end
    end

    errors
  end
end
