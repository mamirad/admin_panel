class AccountsController < ApplicationController
  def index
    @accounts = Accounts::IndexService.new(params).call
  end

  def ledger
    @account = Plutus::Account.find(params[:id])
    @ledger_rows = Accounts::LedgerService.new(@account).call
  end

  def cash_in_shop
    @account = cash_in_shop_account
  end

  def update_cash_in_shop
    Accounts::SetCashInShopBalance.new(params[:balance]).call
    redirect_to cash_in_shop_accounts_path, notice: "Cash in Shop balance updated."
  rescue ArgumentError => error
    @account = cash_in_shop_account
    @balance_error = error.message
    render :cash_in_shop, status: :unprocessable_entity
  end

  def create
    Plutus::Account.create!(
      name: params[:account_name],
      type: params[:account_type]
    )
    redirect_to '/accounts', notice: 'Account created successfully.'
  end

  private

  def cash_in_shop_account
    Plutus::Asset.find_or_create_by!(name: "Cash in Shop")
  end
end
