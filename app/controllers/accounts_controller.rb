class AccountsController < ApplicationController
  def index
    @accounts = Plutus::Account.all.order(:type)
    @accounts = @accounts.paginate(page: params[:page])
  end

  def create
    Plutus::Account.create!(
      name: params[:account_name],
      type: params[:account_type]
    )
    redirect_to '/accounts', notice: 'Account created successfully.'
  end
end
