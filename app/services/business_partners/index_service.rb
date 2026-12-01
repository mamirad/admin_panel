require 'will_paginate/array'
class BusinessPartners::IndexService
  def initialize(params)
    @params = params
    @name = params[:name]
    @mobile = params[:mobile]
    @partner_type = params[:partner_type]
    @customers_without_transactions = params[:customers_without_transactions]
  end

  def call
    all_partners
  end

  private
  attr_reader :name, :params, :mobile, :partner_type, :partners, :customers_without_transactions

  def all_partners
    @partners ||= BusinessPartner.all
                                .then { |scope| filter_by_name(scope) }
                                .then { |scope| filter_by_mobile(scope) }
                                .then { |scope| filter_by_type(scope) }
                                .then { |scope| filter_customers_without_transactions(scope) }
                                .then { |scope| order_by_balance(scope) }
                                .then { |scope| paginate(scope) }
  end

  def filter_by_name(scope)
    return scope if name.blank?

    scope.where("name LIKE ?", "%#{name}%")
  end
  def filter_by_mobile(scope)
    return scope if mobile.blank?

    scope.where("mobile LIKE ?", "%#{mobile}%")
  end

  def filter_by_type(scope)
    return scope if partner_type.blank?

    scope.where(partner_type: partner_type)
  end

  def filter_customers_without_transactions(scope)
    return scope unless customers_without_transactions == "1"
    outstanding_customers = BusinessPartner.customer.includes(:partner_transactions).select{|c|c.balance > 0}
    partial_paid_transactions = PartnerTransaction.payment.where(
      business_partner_id: outstanding_customers.map(&:id),
      transaction_date: Date.today.beginning_of_month..Date.today.end_of_month
    )
    partial_paid_customers = partial_paid_transactions.map(&:business_partner).uniq
    current_month_outstanding_customers = outstanding_customers - partial_paid_customers
    scope.where(id: current_month_outstanding_customers.map(&:id))
  end

  def order_by_balance(scope)
    scope.includes(:partner_transactions).sort_by do |partner|
      if partner.customer?
        partner.balance
      else
        -partner.balance
      end
    end.reverse
  end

  def paginate(scope)
    scope.paginate(page: params[:page], per_page: 20)
  end
end