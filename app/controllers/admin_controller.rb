include ActionView::Helpers::NumberHelper

class AdminController < ApplicationController

  def index
  end

  def setup
    @show_all_games = params[:show_all] == 'true'
    respond_to do |format|
      format.js {
        game = Game.get(params[:barcode], [Game::STATUS[:active], Game::STATUS[:stored]]) if params[:barcode]
        already_scanned = game && Setup.exists?(game: game, event: Event.current)
        @game = Setup.add_game(params[:barcode]) if params[:barcode]
        @scan_status = @game ? (already_scanned ? :warning : :success) : :error
        @message = already_scanned ? 'Already scanned for setup:' : 'Checked in game for setup:'
        @games_left = Game.remaining_from('setups', @show_all_games)
      }
      format.html {
        @games_left = Game.remaining_from('setups', @show_all_games)
      }
    end
  end

  def teardown
    @show_all_games = params[:show_all] == 'true'
    respond_to do |format|
      format.js {
        game = Game.get(params[:barcode], [Game::STATUS[:active], Game::STATUS[:stored]]) if params[:barcode]
        already_scanned = game && Teardown.exists?(game: game, event: Event.current)
        @game = Teardown.add_game(params[:barcode]) if params[:barcode]
        @scan_status = @game ? (already_scanned ? :warning : :success) : :error
        @message = already_scanned ? 'Already scanned for teardown:' : 'Checked in game for teardown:'
        @games_left = Game.remaining_from('teardowns', @show_all_games)
      }
      format.html {
        @games_left = Game.remaining_from('teardowns', @show_all_games)
      }
    end
  end

  def events
    @events = Event.all.order(start_date: :desc)
  end

  def cull
    @game = Game.get(params[:barcode], [Game::STATUS[:active], Game::STATUS[:stored]]) if params[:barcode]
    @message = @game.cull_game if @game
  end

  def cull_missing
    @game = Game.get(params[:barcode], [Game::STATUS[:active], Game::STATUS[:stored]]) if params[:barcode]
    if @game
      message = @game.cull_game
      render json: { success: true, message: message }
    else
      render json: { success: false, message: 'Game not found.' }
    end
  end

  def metrics
    @event = Event.find(params[:event]) if params[:event] # && params[:event].is_a?(Integer)
  end

  def metrics_tab
    unless %w(checkouts_by_title checkouts_by_publisher).include?(params[:tab])
      raise ActionController::RoutingError, 'Unknown metrics tab'
    end

    @event = Event.find(params[:event])
    render partial: "admin/metrics/#{params[:tab]}"
  end

  def suggestions
    @event = Event.find(params[:event]) if params[:event] # && params[:event].is_a?(Integer)
  end

  def purge
    @setup_scanned_only = params[:setup_scanned] == 'true'
    @purge_recommendations = Event.four_events_ago ? Checkout.purge_recommendations(0.5, @setup_scanned_only) : []
  end

  def missing
  end

  def storage
    @show_stored_games = params[:show_stored_games] == 'true'
    if @show_stored_games
      @stored_games = Game.stored.joins(title: :publisher)
                          .includes(title: :publisher)
                          .order('lower(titles.title), games.barcode')
    end

    respond_to do |format|
      format.js {
        @game = Game.get(params[:barcode], [Game::STATUS[:active], Game::STATUS[:stored]]) if params[:barcode]
        already_stored = @game && @game.stored?
        result = @game.add_to_storage if @game
        @message = result[:message] if result
        @scan_status = @game ? (already_stored ? :warning : :success) : :error
        @stored_games_count = Game.stored.count
      }
      format.html {
        @stored_games_count = Game.stored.count
      }
    end
  end

  def titles_csv
    render json: { csv: Title.storage_titles_as_csv }
  end

  def copies_csv
    render json: { csv: Game.storage_copies_as_csv }
  end

  def total_copies_csv
    render json: { csv: Game.total_copies_as_csv }
  end

  def total_titles_csv
    render json: { csv: Title.total_titles_as_csv }
  end

  def setup_tag
    Event.current.update_setup_tag(params[:tag])
    render json: :nothing
  end

  def office_supplies
    @office_supplies = OfficeSupply.active.order(item: :asc).paginate(per_page: 10, page: params[:page])
  end

  def titles
    respond_to do |format|
      format.json { render json: Title.select(:title).distinct.order(:title).map(&:title) }

      @titles = Title.active.search(params[:search]).paginate(per_page: 10, page: params[:page])

      format.html { }
      format.js { render 'titles/titles' }
    end
  end

  def publishers
    respond_to do |format|
      format.json { render json: Publisher.select(:name).distinct.order(:name).map(&:name) }

      @publishers = Publisher.active.search(params[:search]).paginate(per_page: 10, page: params[:page])

      format.html { }
      format.js { render 'publishers/publishers' }
    end
  end

  def reports
  end

  def added_games
    @event = Event.find(params[:event]) if params[:event]
    @games = Game.added_during_show(@event)
  end

  def culled_games
    @event = Event.find(params[:event]) if params[:event]
    @games = Game.culled_during_show(@event)
  end

  def about
  end

  def stats
    curr_event = Event.current
    games = curr_event.top_games()
    titles_count = Game.active.count
    active_checkouts_count = Checkout.for_current_event.active.count
    checked_out = number_to_percentage((active_checkouts_count.to_f / titles_count) * 100)
    titles_played_count = Checkout.for_current_event.joins(game: [:title]).group(:title).count.size
    total_checkouts_count = Checkout.for_current_event.count
    longest_checkout = Checkout.longest_checkout_game_today(curr_event.utc_offset)
    total_hours_played = Checkout.for_current_event.to_a.sum(&:hours_played) / 1.hour
    random_game = Game.random_game()

    render json: {
      current_event: curr_event.short_name,
      games: games,
      random_game: random_game,
      stats: {
        titles: titles_count,
        active_checkouts: active_checkouts_count,
        checked_out: checked_out,
        titles_played: titles_played_count,
        total_checkouts: total_checkouts_count,
        longest_checkout: longest_checkout,
        hours_played: total_hours_played,
      },
      current_offset: curr_event.utc_offset
    }
  end

end
