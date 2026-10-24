class ExpensesController < ApplicationController
  before_action :set_expense, only: %i[ show edit update destroy ]

  # GET /expenses or /expenses.json
  def index
    @filters = params.permit(:q, :expense_account_id, :payment_account_id, :date_from, :date_to)
    @expenses = Expense.includes(:expense_account, :payment_account).order(date_at: :desc, id: :desc)
    @expenses = @expenses.where(expense_account_id: @filters[:expense_account_id]) if @filters[:expense_account_id].present?
    @expenses = @expenses.where(payment_account_id: @filters[:payment_account_id]) if @filters[:payment_account_id].present?
    query = Expense.sanitize_sql_like(@filters[:q].to_s.strip)
    @expenses = @expenses.where("expenses.details LIKE ?", "%#{query}%") if query.present?

    @expense_accounts = Plutus::Expense.order(:name)
    @payment_accounts = Plutus::Asset.order(:name)

    from_date = filter_date(:date_from)
    to_date = filter_date(:date_to)
    @expenses = @expenses.where("date_at >= ?", from_date) if from_date
    @expenses = @expenses.where("date_at <= ?", to_date.end_of_day) if to_date

    @total_amount = @expenses.sum(:amount)
    @expenses = @expenses.paginate(page: params[:page], per_page: 20)
  end

  # GET /expenses/1 or /expenses/1.json
  def show
  end

  # GET /expenses/new
  def new
    @expense = Expense.new
    @expense.date_at = Date.current
  end

  # GET /expenses/1/edit
  def edit
  end

  # POST /expenses or /expenses.json
  def create
    @expense = Expense.new(expense_params)

    respond_to do |format|
      if @expense.save
        format.html { redirect_to @expense, notice: "Expense was successfully created." }
        format.json { render :show, status: :created, location: @expense }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @expense.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /expenses/1 or /expenses/1.json
  def update
    respond_to do |format|
      if @expense.update(expense_params)
        format.html { redirect_to @expense, notice: "Expense was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @expense }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @expense.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /expenses/1 or /expenses/1.json
  def destroy
    @expense.destroy!

    respond_to do |format|
      format.html { redirect_to expenses_path, notice: "Expense was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private

    def filter_date(key)
      return if @filters[key].blank?

      Date.iso8601(@filters[key])
    rescue ArgumentError
      @filter_error = "Enter valid ISO dates for the expense date range."
      nil
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_expense
      @expense = Expense.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def expense_params
      params.expect(expense: [ :date_at, :amount, :details, :expense_account_id, :payment_account_id ])
    end
end
