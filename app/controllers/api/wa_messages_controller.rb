class Api::WaMessagesController < ActionController::API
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
    auth_header = request.headers['Authorization']

    if auth_header && auth_header.start_with?('Basic ')
      encoded_credentials = auth_header.split(' ', 2).last
      decoded_credentials = Base64.decode64(encoded_credentials)
      email, password = decoded_credentials.split(':', 2)
      user = User.find_by(email: email)
      return render json: 'Invalid email or password.', status: :unprocessable_entity if user.blank?
      return render json: 'Invalid email or password.', status: :unprocessable_entity unless user.valid_password?(password)
      set_current_tenant(user)
    end
  end
end