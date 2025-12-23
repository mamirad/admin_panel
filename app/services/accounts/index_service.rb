class Accounts::IndexService
  def initialize(params)
    @params = params
    @account_id = params[:account_id]
    @account_type = params[:account_type]
  end

  def call
    all_accounts
  end

  private
  attr_reader :accounts, :params, :account_id, :account_type



  def all_accounts
   @accounts ||= Plutus::Account.all.order(:type)
                                    .then { |scope| filter_by_id(scope) }
                                    .then { |scope| filter_by_type(scope) }
                                    .then { |scope| paginate(scope) }
 end

  def filter_by_id(scope)
    return scope if account_id.blank?

    scope.where(id: account_id)
  end

  def filter_by_type(scope)
    return scope if account_type.blank?

    scope.where(type: account_type)
  end

  def paginate(scope)
    scope.paginate(page: params[:page], per_page: 20)
  end
end