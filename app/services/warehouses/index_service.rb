class Warehouses::IndexService
  def initialize(params)
    @params = params
    @id = params[:id]
    @name = params[:name]
    @status = params[:status]
    @warehouse_type = params[:warehouse_type]
    @code = params[:code]
  end

  def call
    all_warehouses
  end

  private

  attr_reader :id, :params, :name, :status, :warehouse_type, :code, :warehouses

  def all_warehouses
    @warehouses ||= Warehouse.all
                            .then { |scope| filter_by_id(scope) }
                            .then { |scope| filter_by_name(scope) }
                            .then { |scope| filter_by_type(scope) }
                            .then { |scope| filter_by_code(scope) }
                            .then { |scope| filter_by_status(scope) }
                            .then { |scope| paginate(scope) }
  end

  def filter_by_id(scope)
    return scope if id.blank?

    scope.where(id: id)
  end

  def filter_by_name(scope)
    return scope if name.blank?

    scope.where("name ILIKE ?", "%#{name}%")
    end
  def filter_by_code(scope)
    return scope if code.blank?

    scope.where("code ILIKE ?", "%#{code}%")
  end

  def filter_by_type(scope)
    return scope if warehouse_type.blank?

    scope.where(warehouse_type: warehouse_type)
    end
  def filter_by_status(scope)
    return scope if status.blank?

    scope.where(status: status)
  end

  def paginate(scope)
    scope.paginate(page: params[:page], per_page: 20)
  end
end