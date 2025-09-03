class WaMessages::IndexService
  def initialize(scope:, params:)
    @params = params
    @scope  = scope
  end

  def call
    scope.then {|scope| filter_by_campaign(scope)}
         .then {|scope| filter_by_status(scope)}
  end

  
  private
  attr_reader :params, :scope

  def filter_by_campaign(scope)
    return scope if params[:campaign_id].blank?

    scope.where(campaign_id: params[:campaign_id])
  end

  def filter_by_status(scope)
    return scope if params[:status].blank?

    scope.where(status: params[:status])
  end
end