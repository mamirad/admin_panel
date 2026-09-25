module Admin
  class PromotionsController < BaseController
    before_action :set_promotion, only: %i[edit update destroy]

    def index
      @promotions = Promotion.order(active: :desc, priority: :desc, created_at: :desc)
    end

    def new
      @promotion = Promotion.new(active: true, scope: "product", promo_type: "percent_off")
    end

    def create
      @promotion = Promotion.new(promotion_params)
      if @promotion.save
        redirect_to admin_promotions_path, notice: "Promotion created."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @promotion.update(promotion_params)
        redirect_to admin_promotions_path, notice: "Promotion updated.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @promotion.destroy!
      redirect_to admin_promotions_path, notice: "Promotion deleted.", status: :see_other
    end

    private

    def set_promotion
      @promotion = Promotion.find(params[:id])
    end

    def promotion_params
      params.expect(promotion: [:name, :promo_type, :scope, :product_id, :value, :buy_qty, :get_qty,
                                :min_order_amount, :starts_at, :ends_at, :priority, :stackable, :active])
    end
  end
end