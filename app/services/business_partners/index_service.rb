class BusinessPartners::IndexService
  def initialize(params)
    @params = params
    @name = params[:name]
    @mobile = params[:mobile]
    @partner_type = params[:partner_type]
  end

  def call
    all_partners
  end

  private
  attr_reader :name, :params, :mobile, :partner_type, :partners



  def all_partners
   @partners ||= BusinessPartner.all
                                .then { |scope| filter_by_name(scope) }
                                .then { |scope| filter_by_mobile(scope) }
                                .then { |scope| filter_by_type(scope) }
                                .then { |scope| paginate(scope) }
 end

  def filter_by_name(scope)
    return scope if name.blank?

    scope.where("name ILIKE ?", "%#{name}%")
  end
  def filter_by_mobile(scope)
    return scope if mobile.blank?

    scope.where("mobile ILIKE ?", "%#{mobile}%")
  end

  def filter_by_type(scope)
    return scope if partner_type.blank?

    scope.where(partner_type: partner_type)
  end

  def paginate(scope)
    scope.paginate(page: params[:page], per_page: 20)
  end
end