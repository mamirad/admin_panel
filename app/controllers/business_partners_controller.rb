class BusinessPartnersController < ApplicationController
  before_action :set_business_partner, only: %i[ show edit update destroy ]

  # GET /business_partners or /business_partners.json
  def index
    @business_partners = BusinessPartners::IndexService.new(params).call
    # @business_partners = BusinessPartner.all
  end

  # GET /business_partners/1 or /business_partners/1.json
  def show
  end

  # GET /business_partners/new
  def new
    @business_partner = BusinessPartner.new
  end

  # GET /business_partners/1/edit
  def edit
  end

  # POST /business_partners or /business_partners.json
  def create
    @business_partner = BusinessPartner.new(business_partner_params)

    respond_to do |format|
      if @business_partner.save
        format.html { redirect_to @business_partner, notice: "Business partner was successfully created." }
        format.json { render :show, status: :created, location: @business_partner }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @business_partner.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /business_partners/1 or /business_partners/1.json
  def update
    respond_to do |format|
      if @business_partner.update(business_partner_params)
        format.html { redirect_to @business_partner, notice: "Business partner was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @business_partner }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @business_partner.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /business_partners/1 or /business_partners/1.json
  def destroy
    @business_partner.destroy!

    respond_to do |format|
      format.html { redirect_to business_partners_path, notice: "Business partner was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_business_partner
      @business_partner = BusinessPartner.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def business_partner_params
      params.expect(business_partner: [ :name, :partner_type, :status, :email, :phone, :mobile, :website, :address_line_1, :address_line_2, :city, :state, :postal_code, :country, :tax_number, :registration_number, :payment_terms, :credit_limit, :notes ])
    end
end
