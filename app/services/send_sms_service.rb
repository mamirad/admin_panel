class SendSmsService < BaseService
  def initialize(message:, device:)
    @message = message
    @device = device
    super(device: device)
  end

  def call
    wait   = Selenium::WebDriver::Wait.new(timeout: 20)
    puts "Sending message to #{message.wa_number}..."
    driver.get("https://web.whatsapp.com/send?phone=#{message.wa_number}")


    # begin
    # continue_btn = Selenium::WebDriver::Wait.new(timeout: 20).until do
    #    driver.find_element(xpath: "//button//div[text()='Continue']") rescue nil
    # end
    # continue_btn.click if continue_btn
    # rescue Selenium::WebDriver::Error::TimeoutError
    # puts "⚠️ Continue to Chat button not found, skipping..."
    # end

    input_box = wait.until do
      driver.find_element(xpath: "//div[@contenteditable='true' and @data-tab='10']") rescue nil
    end

    input_box.send_keys(message.msg)
    input_box.send_keys(:enter)

    puts "✅ Sent to #{message.wa_number}"
    sleep 20
    message.sent!

    rescue Exception => e
      puts "Exception #{e.message}"
      message.error = e.message
      message.failed!
    ensure
      driver.quit
  end

  private
  attr_reader :message, :device
end