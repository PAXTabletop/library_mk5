class OfficeSuppliesController < ApplicationController

  def create
    @office_supply = OfficeSupply.create(params.permit(:item, :quantity, :notes))
    @office_supplies = OfficeSupply.active.order(item: :asc).paginate(per_page: 10, page: params[:page])
  end

  def edit
    @office_supply = OfficeSupply.find(params[:id]) if params[:id]
    @office_supply = OfficeSupply.new if @office_supply.nil?
  end

  def update
    @office_supply = OfficeSupply.find(params[:id])
    @office_supply.update(params.permit(:item, :quantity, :notes))
  end

  def cancel
    @office_supply = OfficeSupply.find(params[:id]) unless params[:id].empty?
    @office_supply = OfficeSupply.new if @office_supply.nil?
  end

  def delete
    @office_supply_id = params[:id]
    OfficeSupply.find(params[:id]).update(deleted: true)

    @office_supplies = OfficeSupply.active.order(item: :asc).paginate(per_page: 10, page: params[:page])
  end

  def recently_deleted
    @office_supplies = OfficeSupply.where(deleted: true).order(updated_at: :desc).limit(5)
  end

  def restore
    @office_supply = OfficeSupply.find(params[:id])
    @office_supply.update(deleted: false)
  end

end
