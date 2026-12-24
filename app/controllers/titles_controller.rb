class TitlesController < ApplicationController

  def publishers
    title = params[:title].to_s
    publishers = if title.strip.empty?
      []
    else
      Publisher.joins(:titles)
               .where('lower(titles.title) = lower(?)', Game.format(title))
               .where.not(name: [nil, ''])
               .distinct.pluck(:name).sort
    end
    render json: publishers
  end

  def edit
    @title = Title.find(params[:id]) if params[:id]
  end

  def update
    @title = Title.find(params[:id])
    @title.update(params.permit(:title, :publisher_id))
  end

  def cancel
    @title = Title.find(params[:id])
  end

  def merge
    ids = Array(params[:ids]).map(&:to_s).uniq
    target_id = params[:target_id].to_s
    unless ids.size == 2 && ids.all? { |id| id =~ /\A[1-9]\d*\z/ } && ids.include?(target_id)
      render json: { error: 'Select exactly two titles and choose one of them to keep.' }, status: :unprocessable_entity
      return
    end

    Title.transaction do
      titles = Title.where(id: ids).order(:id).lock.to_a
      raise ActiveRecord::RecordNotFound unless titles.size == ids.size

      source_ids = ids - [target_id]
      Game.where(title_id: source_ids).update_all(title_id: target_id)
      titles.reject { |title| title.id.to_s == target_id }.each(&:destroy!)
    end

    render json: { merged: true }
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'A selected title no longer exists. Reload the page and select again.' }, status: :conflict
  rescue ActiveRecord::RecordNotDestroyed
    render json: { error: 'The titles could not be merged. No changes were saved.' }, status: :unprocessable_entity
  end

  def csv
    render json: { csv: Title.titles_as_csv }
  end

end
