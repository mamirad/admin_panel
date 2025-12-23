class AccountsController < ApplicationController
  def index
    @accounts = Accounts::IndexService.new(params).call
  end

  def create
    Plutus::Account.create!(
      name: params[:account_name],
      type: params[:account_type]
    )
    redirect_to '/accounts', notice: 'Account created successfully.'
  end
end
