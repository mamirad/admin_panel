class InventoryTransfersController < ApplicationController
  before_action :set_inventory_transfer, only: %i[show]

  def index
    @inventory_transfers = InventoryTransfer.includes(:inventory, :source_warehouse, :destination_warehouse).order(transfer_date: :desc)
  end

  def show
  end

  def new
    @inventory_transfer = InventoryTransfer.new
  end

  def create
    @inventory_transfer = InventoryTransfer.new(inventory_transfer_params)

    if @inventory_transfer.save
      redirect_to @inventory_transfer, notice: "Inventory transfer created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_inventory_transfer
    @inventory_transfer = InventoryTransfer.find(params[:id])
  end

  def inventory_transfer_params
    params.expect(inventory_transfer: [:inventory_id, :source_warehouse_id, :destination_warehouse_id, :quantity, :status, :reference_no, :transfer_date])
  end
end
