class WaMessagesController < ApplicationController
  before_action :set_wa_message, only: %i[ show edit update destroy resend ]

  # GET /wa_messages or /wa_messages.json
  def index
    @wa_messages = WaMessage.all.order(id: :desc)
    @wa_messages = WaMessages::IndexService.new(scope:@wa_messages, params: params).call
  end

  # GET /wa_messages/1 or /wa_messages/1.json
  def show
  end

  # GET /wa_messages/new
  def new
    @wa_message = WaMessage.new
  end

  # GET /wa_messages/1/edit
  def edit
  end

  # POST /wa_messages or /wa_messages.json
  def create
    @wa_message = WaMessage.new(wa_message_params)
    respond_to do |format|
      if @wa_message.save
        @wa_message.process_sms
        format.html { redirect_to @wa_message, notice: "Wa message was successfully created." }
        format.json { render :show, status: :created, location: @wa_message }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @wa_message.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /wa_messages/1 or /wa_messages/1.json
  def update
    respond_to do |format|
      if @wa_message.update(wa_message_params)
        format.html { redirect_to @wa_message, notice: "Wa message was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @wa_message }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @wa_message.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /wa_messages/1 or /wa_messages/1.json
  def destroy
    @wa_message.destroy!

    respond_to do |format|
      format.html { redirect_to wa_messages_path, notice: "Wa message was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  def resend
    @wa_message.process_sms
    respond_to do |format|
      format.html { redirect_to @wa_message, notice: "Wa message was successfully resend.", status: :see_other }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_wa_message
      @wa_message = WaMessage.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def wa_message_params
      params.expect(wa_message: [ :msg, :status, :wa_number, :device_id , wa_files:[] ])
    end
end
