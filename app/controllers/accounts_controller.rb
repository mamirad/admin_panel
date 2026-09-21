class AccountsController < ApplicationController
  def index
    @accounts = Accounts::IndexService.new(params).call
  end

  def ledger
    @account = Plutus::Account.find(params[:id])
    @ledger_rows = Accounts::LedgerService.new(@account).call
  end

  def create
    Plutus::Account.create!(
      name: params[:account_name],
      type: params[:account_type]
    )
    redirect_to '/accounts', notice: 'Account created successfully.'
  end
end
