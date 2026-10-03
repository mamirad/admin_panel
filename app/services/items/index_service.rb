class Items::IndexService
  def initialize(params)
    @params = params
    @name = params[:name]
    @product_kind = params[:product_kind]
    @unit_of_measure = params[:unit_of_measure]
    @valuation_method = params[:valuation_method]
    @sku = params[:sku]
    @status = params[:status]
  end

  def call
    all_items
  end

  private
  attr_reader :name, :status, :sku, :product_kind, :params, :unit_of_measure, :valuation_method, :items



  def all_items
  @items = Item.with_attached_image
                .then { |scope| filter_by_name(scope) }
                .then { |scope| filter_by_product_kind(scope) }
                .then { |scope| filter_by_unit_of_measure(scope) }
                .then { |scope| filter_by_valuation_method(scope) }
                .then { |scope| filter_by_sku(scope) }
                .then { |scope| filter_by_status(scope) }
                .then { |scope| paginate(scope) }
 end

  def filter_by_name(scope)
    return scope if name.blank?

    scope.where("name ILIKE ?", "%#{name}%")
  end
  def filter_by_product_kind(scope)
    return scope if product_kind.blank?
    scope.where(product_kind: product_kind)
  end
  def filter_by_unit_of_measure(scope)
    return scope if unit_of_measure.blank?

    scope.where(unit_of_measure: unit_of_measure)
    end
  def filter_by_valuation_method(scope)
    return scope if valuation_method.blank?

    scope.where(valuation_method: valuation_method)
    end
  def filter_by_sku(scope)
    return scope if sku.blank?

    scope.where("sku ILIKE ?", "%#{sku}%")
  end

  def filter_by_status(scope)
    return scope if status.blank?

    scope.where(status: status)
  end

  def paginate(scope)
    scope.paginate(page: params[:page], per_page: 20)
  end
end