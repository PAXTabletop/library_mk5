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

  def csv
    render json: { csv: Title.titles_as_csv }
  end

end
