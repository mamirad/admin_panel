class InventoriesController < ApplicationController
  before_action :set_inventory, only: %i[ show edit update destroy ]

  # GET /inventories or /inventories.json
  def index
    @inventories = Inventories::IndexService.new(params).call
    respond_to do |format|
      format.html
      format.json { render json: @inventories }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "main-content",
          partial: "inventories/list",
          locals: { inventories: @inventories }
        )
      end
    end
  end

  # GET /inventories/1 or /inventories/1.json
  def show
    respond_to do |format|
      format.html
      format.json { render json: @inventory }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "main-content",
          partial: "inventories/show",
          locals: { inventory: @inventory }
        )
      end
    end
  end

  # GET /inventories/new
  def new
    @inventory = Inventory.new
    @inventory.transaction_type = params[:transaction_type].presence || :purchase
    @inventory.transaction_date = Date.current
    @inventory.credit = Plutus::Account.find_by(name: "Accounts Payable").id
    respond_to do |format|
      format.html
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "main-content",
          partial: "inventories/form",
          locals: { inventory: @inventory }
        )
      end
    end
  end

  # GET /inventories/1/edit
  def edit
    respond_to do |format|
      format.html
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "main-content",
          template: "inventories/edit",
          locals: { inventory: @inventory }
        )
      end
    end
  end

  # POST /inventories or /inventories.json
  def create
    @inventory = Inventory.new(inventory_params)

    respond_to do |format|
      if @inventory.save
        format.html { redirect_to @inventory, notice: "Inventory was successfully created." }
        format.json { render :show, status: :created, location: @inventory }
        format.turbo_stream do
          flash.now[:notice] = "Inventory was successfully created."
          render turbo_stream: [
            turbo_stream.replace("main-content", template: "inventories/show", locals: { inventory: @inventory }),
            helpers.turbo_stream_toast
          ]
        end
      else
        flash.now[:alert] = @inventory.errors.full_messages.join(", ")
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @inventory.errors, status: :unprocessable_entity }
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("main-content", partial: "inventories/form", locals: { inventory: @inventory }),
            helpers.turbo_stream_toast
          ], status: :unprocessable_entity
        end
      end
    end
  end

  # PATCH/PUT /inventories/1 or /inventories/1.json
  def update
    respond_to do |format|
      if false #@inventory.update(inventory_params)
        format.html { redirect_to @inventory, notice: "Inventory was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @inventory }
        format.turbo_stream do
          flash.now[:notice] = "Inventory was successfully updated."
          render turbo_stream: [
            turbo_stream.replace("main-content", template: "inventories/show", locals: { inventory: @inventory }),
            helpers.turbo_stream_toast
          ]
        end
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @inventory.errors, status: :unprocessable_entity }
        format.turbo_stream do
          flash.now[:alert] = @inventory.errors.full_messages.join(", ")
          render turbo_stream: [
            turbo_stream.replace("main-content", template: "inventories/edit", locals: { inventory: @inventory }),
            helpers.turbo_stream_toast
          ], status: :unprocessable_entity
        end
      end
    end
  end

  # DELETE /inventories/1 or /inventories/1.json
  def destroy
    # @inventory.destroy!

    respond_to do |format|
      format.html { redirect_to inventories_path, notice: "Inventory was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
      format.turbo_stream { redirect_to inventories_path, notice: "Inventory was successfully destroyed.", status: :see_other }
    end
  end

  def ledger
    @item_id = params[:item_id]
    @warehouse_id = params[:warehouse_id]
    @ledger_rows = Inventory::LedgerService.new(item_id: @item_id, warehouse_id: @warehouse_id).call

    respond_to do |format|
      format.json { render json: @ledger_rows }
      format.html { render :ledger }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("main-content", template: "inventories/ledger")
      end
    end
  end

  def balance
    @item_id = params[:item_id]
    @warehouse_id = params[:warehouse_id]
    @balance = Inventory::BalanceService.new(item_id: @item_id, warehouse_id: @warehouse_id).call

    respond_to do |format|
      format.json { render json: { item_id: @item_id, warehouse_id: @warehouse_id, balance: @balance } }
      format.html { render :balance }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("main-content", template: "inventories/balance")
      end
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_inventory
      @inventory = Inventory.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def inventory_params
      params.expect(inventory: [
        :item_id,
        :warehouse_id,
        :business_partner_id,
        :transaction_type,
        :quantity,
        :total_inventory_amount,
        :unit_purchase_cost,
        :unit_sale_cost,
        :unit_of_measure,
        :status,
        :description,
        :barcode,
        :batch_number,
        :expiry_date,
        :reorder_level,
        :reorder_quantity,
        :reserved_quantity,
        :transaction_date,
        :reference_type,
        :reference_id,
        :note,
        :credit,
        expenses_attributes: [[
          :id,
          :date_at,
          :amount,
          :details,
          :expense_account_id,
          :payment_account_id,
          :_destroy
        ]]
      ])
    end
end
