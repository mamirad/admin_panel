class Contacts::IndexService
  def initialize(scope:, params:)
    @params = params
    @scope  = scope
  end

  def call
    scope.then {|scope| filter_by_campaign(scope)}
  end

  
  private
  attr_reader :params, :scope

  def filter_by_campaign(scope)
    return scope if params[:campaign_id].blank?

    scope.joins(:campaign_contacts).where(campaign_contacts: {campaign_id: params[:campaign_id]})
  end
end