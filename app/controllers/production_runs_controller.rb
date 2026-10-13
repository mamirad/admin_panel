class ProductionRunsController < ApplicationController
  before_action :set_production_run, only: %i[show complete]

  def index
    @production_runs = ProductionRun.includes(
      :output_warehouse,
      { production_run_inputs: { inventory: :item } },
      :production_run_outputs
    ).order(production_date: :desc)
  end

  def show
  end

  def complete
    unless @production_run.pending?
      redirect_to production_runs_path, alert: "Only pending production runs can be completed."
      return
    end

    if @production_run.update(status: :completed)
      redirect_to production_runs_path, notice: "Production run completed and outputs added to inventory."
    else
      redirect_to production_runs_path, alert: @production_run.errors.full_messages.to_sentence
    end
  end

  def new
    @production_run = ProductionRun.new
    @production_run.production_run_inputs.build
    load_input_inventories
  end

  def create
    @production_run = ProductionRun.new(production_run_params)

    if @production_run.save
      redirect_to @production_run, notice: "Production run created successfully."
    else
      load_input_inventories
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_production_run
    @production_run = ProductionRun.includes(
      :output_warehouse,
      { production_run_inputs: { inventory: :item } },
      { production_run_outputs: :item }
    ).find(params[:id])
  end

  def production_run_params
    params.expect(production_run: [
      :output_warehouse_id,
      :production_date,
      :reference_no,
      production_run_inputs_attributes: [[
        :id,
        :inventory_id,
        :quantity_consumed,
        :quantity_wasted,
        :waste_reason,
        :_destroy
      ]]
    ])
  end

  def load_input_inventories
    @input_inventories = Inventory.includes(:item, :warehouse)
                                  .where("remaining_quantity > 0")
                                  .order("items.name ASC")
  end
end
