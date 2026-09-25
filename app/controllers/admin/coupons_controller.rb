module Admin
  class CouponsController < BaseController
    before_action :set_coupon, only: %i[show edit update destroy]

    def index
      @coupons = Coupon.order(created_at: :desc)
    end

    def show
      @redemptions = @coupon.coupon_redemptions.includes(:sale, :business_partner).order(created_at: :desc)
    end

    def new
      @coupon = Coupon.new(active: true)
    end

    def create
      @coupon = Coupon.new(coupon_params)
      if @coupon.save
        redirect_to admin_coupon_path(@coupon), notice: "Coupon created."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @coupon.update(coupon_params)
        redirect_to admin_coupon_path(@coupon), notice: "Coupon updated.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @coupon.destroy!
      redirect_to admin_coupons_path, notice: "Coupon deleted.", status: :see_other
    end

    def generate_code
      render json: { code: Coupon.generate_code }
    end

    private

    def set_coupon
      @coupon = Coupon.find(params[:id])
    end

    def coupon_params
      params.expect(coupon: [:code, :discount_type, :value, :min_order_amount, :max_discount_amount,
                             :starts_at, :expires_at, :usage_limit, :per_customer_limit,
                             :business_partner_id, :active])
    end
  end
end