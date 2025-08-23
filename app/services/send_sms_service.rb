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
    type_and_send_message
    document_attachment_and_send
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
  attr_reader :message, :device, :wait

  def open_chat
    puts "opening chat to #{message.wa_number}..."
    driver.get("https://web.whatsapp.com/send?phone=#{message.wa_number}")
    attach_btn = wait.until do  
     driver.find_element(xpath: "//button[@title='Attach' and @data-tab='10']") rescue nil
    end
    attach_btn.click
  end

  def type_and_send_message
    input_box = wait.until do
      driver.find_element(xpath: "//div[@contenteditable='true' and @data-tab='10']") rescue nil
    end

    input_box.send_keys(message.msg)
    input_box.send_keys(:enter)
  end

  def document_attachment_and_send
    return if message.wa_files.count == 0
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
end