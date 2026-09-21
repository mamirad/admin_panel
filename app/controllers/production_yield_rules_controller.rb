class ProductionYieldRulesController < ApplicationController
  before_action :set_production_yield_rule, only: %i[edit update destroy]

  def index
    @production_yield_rules = ProductionYieldRule.includes(:input_item, :output_item).order(:input_item_id, :output_category, :output_item_id)
  end

  def new
    @production_yield_rule = ProductionYieldRule.new
  end

  def create
    @production_yield_rule = ProductionYieldRule.new(production_yield_rule_params)

    if @production_yield_rule.save
      redirect_to production_yield_rules_path, notice: "Production yield rule was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @production_yield_rule.update(production_yield_rule_params)
      redirect_to production_yield_rules_path, notice: "Production yield rule was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @production_yield_rule.destroy!
    redirect_to production_yield_rules_path, notice: "Production yield rule was successfully deleted.", status: :see_other
  end

  private

  def set_production_yield_rule
    @production_yield_rule = ProductionYieldRule.find(params[:id])
  end

  def production_yield_rule_params
    params.expect(production_yield_rule: [:input_item_id, :output_item_id, :expected_ratio, :sale_price, :cost, :output_category])
  end
end
