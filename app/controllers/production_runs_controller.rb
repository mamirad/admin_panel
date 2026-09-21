class ProductionRunsController < ApplicationController
  before_action :set_production_run, only: %i[show]

  def index
    @production_runs = ProductionRun.includes(:inventory, :warehouse, :production_run_outputs).order(production_date: :desc)
  end

  def show
  end

  def new
    @production_run = ProductionRun.new
  end

  def create
    @production_run = ProductionRun.new(production_run_params)

    if @production_run.save
      redirect_to @production_run, notice: "Production run created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_production_run
    @production_run = ProductionRun.find(params[:id])
  end

  def production_run_params
    params.expect(production_run: [:inventory_id, :warehouse_id, :quantity_consumed, :production_date, :reference_no, :status])
  end
end
