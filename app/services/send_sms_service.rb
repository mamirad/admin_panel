require "open-uri"
class SendSmsService < BaseService
  def initialize(message:, device:)
    @message = message
    @device = device
    super(device: device)
    ActiveStorage::Current.url_options = { host: 'http://167.86.102.171:8083' }
  end

  def call
    @wait   = Selenium::WebDriver::Wait.new(timeout: 20)
    
    open_chat
    sleep 20
    inactive_device
    simple_sms
    sms_with_attachments  unless message.wa_files.count == 0
    sleep 60
    update_sms_status

    rescue Exception => e
      puts "Exception #{e.message}"
      message.error = e.message
      message.failed!
    ensure
      driver.quit
  end

  private
  attr_reader :message, :device, :wait

  def open_chat
    puts "opening chat to #{message.wa_number}..."
    driver.get("https://web.whatsapp.com/send?phone=#{message.wa_number}")
  end

  def simple_sms
    input_box = wait.until do
      driver.find_element(xpath: "//div[@contenteditable='true' and @data-tab='10']") rescue nil
    end

    input_box.send_keys(message.msg)
    input_box.send_keys(:enter)
  end

  def sms_with_attachments
    attach_btn = wait.until do  
     driver.find_element(xpath: "//button[@title='Attach' and @data-tab='10']") rescue nil
    end
    attach_btn.click
    file_inputs = driver.find_elements(css: "input[type='file']")
    puts "Detected #{file_inputs.size} file input element(s)."
    doc_input = file_inputs.find { |el| el.attribute('accept') == "*/*" } || file_inputs.first

    file_paths = message.wa_files.map(&:url).map.with_index do |url, i|
      download_file(url, "file_#{i}#{File.extname(URI.parse(url).path)}")
    end

    doc_input.send_keys(file_paths.join("\n"))

    sleep 30

    send_btn = wait.until do
      driver.find_element(css: "span[data-icon='wds-ic-send-filled']")
    end
    send_btn.click
  end

  def download_file(url, filename)
    file_path = "/tmp/#{filename}"
    File.open(file_path, "wb") do |file|
      file.write(URI.open(url).read)
    end
    file_path
  end

  def inactive_device
    if driver.page_source.include?("Linked devices")
      device.device_failed!
      raise 'Device is not active.'
    end
  end

  def update_sms_status
    last_msg = wait.until do
      driver.find_elements(xpath: "//div[contains(@class,'message-out')]").last
    end

    # Find the status icon inside the last sent message
    status_icon = last_msg.find_element(css: "span[data-icon]").attribute("data-icon")
    puts "✅ Sent to #{status_icon}"
    case status_icon
    when "msg-time"
      message.failed!
    when "msg-check"
      message.sent!
    when "msg-dblcheck"
      message.sent!
    when "msg-dblcheck-ack"
      message.sent!
    when "document-PNG-icon"
      message.sent!
    when "document-JPE-icon"
      message.sent!
    when "document-PDF-icon"
      message.sent!
    else
      raise 'update sms status not found'
    end
  end
end