class Api::WaMessagesController < ActionController::API
  include ActionController::HttpAuthentication::Basic::ControllerMethods

  before_action :authenticate_api_user!
  before_action :set_wa_message, only: %i[ show edit update destroy ]
  set_current_tenant_through_filter

  def create
    @wa_message = WaMessage.new(wa_message_params)
    if @wa_message.save
      @wa_message.process_sms
      render json: @wa_message, status: :created
    else
      render json: @wa_message.errors, status: :unprocessable_entity
    end

  end

  def show
    render json: @wa_message, status: :ok
  end

  def index
    @wa_messages = WaMessage.all.order(id: :desc)
    render json: @wa_messages, status: :ok
  end
  private
  # Use callbacks to share common setup or constraints between actions.
  def set_wa_message
    @wa_message = WaMessage.find(params.expect(:id))
  end
  
  def wa_message_params
    params.expect(wa_message: [ :msg, :status, :wa_number, :device_id , wa_files:[] ])
  end

  def authenticate_api_user!
    authenticate_or_request_with_http_basic do |email, password|
      user = User.find_by(email: email)
      user_authorized = user&.valid_password?(password)
      return set_current_tenant(user) if user_authorized

      render json: 'Invalid email or password. Try again', status: :unprocessable_entity
    end
  end
end