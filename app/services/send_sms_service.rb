require "open-uri"
class SendSmsService < BaseService
  def initialize(message:, device:)
    @message = message
    @device = device
    super(device: device)
    ActiveStorage::Current.url_options = { host: 'http://167.86.102.171:8083' }
    # ActiveStorage::Current.url_options = { host: 'http://localhost:3000' }
  end

  def call
    @wait   = Selenium::WebDriver::Wait.new(timeout: 20)
    open_chat
    inactive_device
    simple_sms
    sms_with_attachments  unless message.wa_files.count == 0
    human_delay(60, 70)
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
    human_delay(20, 30)
    human_scroll(rand(1..3))
    human_mouse_wiggle
  end

  def simple_sms
    puts "simple sms to #{message.wa_number}..."
    input_box = wait.until do
      driver.find_element(xpath: "//div[@contenteditable='true' and @data-tab='10']") rescue nil
    end

    human_type(input_box, message.msg)
    human_delay(0.5, 1.5)
    input_box.send_keys(:enter)
  rescue Exception => e
    raise "simple_sms #{e.message}"
  end

  def sms_with_attachments
    click_attachment_btn
    files_attachment
    human_delay(25, 35)
    send_attachment_btn
  end

  def click_attachment_btn
    puts "click attachment to #{message.wa_number}..."
    attach_btn = wait.until do  
     driver.find_element(xpath: "//button[@title='Attach' and @data-tab='10']") rescue nil
    end

    human_click(attach_btn)
  rescue Exception => e
    raise "click_attachment_btn #{e.message}"
  end

  def files_attachment
    puts "linking attachments #{message.wa_number}..."
    file_inputs = wait.until do 
      driver.find_elements(css: "input[type='file']")
    end
    puts "Detected #{file_inputs.size} file input element(s)."
    doc_input = file_inputs.find { |el| el.attribute('accept') == "*/*" } || file_inputs.first

    file_paths = message.wa_files.map(&:url).map.with_index do |url, i|
      download_file(url, "file_#{i}#{File.extname(URI.parse(url).path)}")
    end

    doc_input.send_keys(file_paths.join("\n"))
  rescue Exception => e
    raise "files_attachment #{e.message}"
  end

  def send_attachment_btn
    puts "attachment sent #{message.wa_number}..."
    send_btn = wait.until do
      driver.find_element(css: "span[data-icon='wds-ic-send-filled']")
    end
    human_click(send_btn)
  rescue Exception => e
    raise "send_attachment_btn #{e.message}"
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
      puts "In active device #{message.wa_number}..."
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
    when "tail-out"
      message.sent!
    when "document-WEB-icon"
      message.sent!
    else
      raise "update sms status #{status_icon} not found."
    end
  end
end
