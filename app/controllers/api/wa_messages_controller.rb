class Api::WaMessagesController < ActionController::API
  before_action :authenticate_api_user!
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
  def wa_message_params
    params.expect(wa_message: [ :msg, :status, :wa_number, :device_id ])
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