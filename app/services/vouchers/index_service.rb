class Vouchers::IndexService
    def initialize(params)
      @params = params
      @voucher_id = params[:voucher_id]
      @voucher_code = params[:voucher_code]
      @voucher_start_date = params[:voucher_start_date]
      @voucher_end_date = params[:voucher_end_date]
      @voucher_type = params[:voucher_type]
      @voucher_amount = params[:voucher_amount]
      @voucher_status = params[:voucher_status]
    end

    def call
      all_vouchers
    end

    private
    attr_reader :accounts, :params, :voucher_id, :voucher_code, :voucher_start_date, :voucher_end_date, :voucher_type, :voucher_amount, :voucher_status



    def all_vouchers
     @accounts ||= Voucher.all.includes(:plutus_entries)
     .then { |scope| filter_by_id(scope) }
     .then { |scope| filter_by_code(scope) }
     .then { |scope| filter_by_start_date(scope) }
     .then { |scope| filter_by_end_date(scope) }
     .then { |scope| filter_by_voucher_type(scope) }
     .then { |scope| filter_by_voucher_amount(scope) }
     .then { |scope| filter_by_status(scope) }
     .then { |scope| paginate(scope) }
   end

   def filter_by_id(scope)
    return scope if voucher_id.blank?

    scope.where(id: voucher_id)
  end

  def filter_by_code(scope)
    return scope if voucher_code.blank?

    scope.where(voucher_code: voucher_code)
  end

  def filter_by_start_date(scope)
    return scope if voucher_start_date.blank?

    scope.where('voucher_date >= ?', voucher_start_date)
  end

  def filter_by_end_date(scope)
    return scope if voucher_end_date.blank?

    scope.where('voucher_date <= ?', voucher_end_date)
  end

  def filter_by_voucher_type(scope)
    return scope if voucher_type.blank?

    scope.where(voucher_type: voucher_type)
  end

  def filter_by_voucher_amount(scope)
    return scope if voucher_amount.blank?

    scope.where(amount: voucher_amount)
  end

  def filter_by_status(scope)
    return scope if voucher_status.blank?

    scope.where(status: voucher_status)
  end

  def paginate(scope)
    scope.paginate(page: params[:page], per_page: 20)
  end
end
