class PublishersController < ApplicationController

  def edit
    @publisher = Publisher.find(params[:id]) if params[:id]
  end

  def update
    @publisher = Publisher.find(params[:id])
    @publisher.update(params.permit(:name))
  end

  def cancel
    @publisher = Publisher.find(params[:id])
  end

  def merge
    ids = Array(params[:ids]).map(&:to_s).uniq
    target_id = params[:target_id].to_s
    unless ids.size == 2 && ids.all? { |id| id =~ /\A[1-9]\d*\z/ } && ids.include?(target_id)
      render json: { error: 'Select exactly two publishers and choose one of them to keep.' }, status: :unprocessable_entity
      return
    end

    Publisher.transaction do
      publishers = Publisher.where(id: ids).order(:id).lock.to_a
      raise ActiveRecord::RecordNotFound unless publishers.size == ids.size

      source_ids = ids - [target_id]
      Title.where(publisher_id: source_ids).update_all(publisher_id: target_id)
      publishers.reject { |publisher| publisher.id.to_s == target_id }.each(&:destroy!)
    end

    render json: { merged: true }
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'A selected publisher no longer exists. Reload the page and select again.' }, status: :conflict
  rescue ActiveRecord::RecordNotDestroyed
    render json: { error: 'The publishers could not be merged. No changes were saved.' }, status: :unprocessable_entity
  end

end
