class RefreshDevicesService < BaseService
  def initialize(device:)
    @device = device
    super
  end
  def call
    @wait = Selenium::WebDriver::Wait.new(timeout: 50)
    open_chat
    sleep 30
    if driver.page_source.include?("Linked devices")
      @device.device_failed!
    else
      test_sms
    end
  rescue Exception => e
    puts "Exception #{e.message}"
  ensure
    driver.quit
  end

  private
  attr_reader :wait

  def open_chat
    puts "opening home page ..."
    driver.get("https://web.whatsapp.com/send?phone=923014965032")
  end

  def test_sms
    puts "Device status checking. .."
    input_box = wait.until do
      driver.find_element(xpath: "//div[@contenteditable='true' and @data-tab='10']") rescue nil
    end
    puts "Device status OK ..."
  rescue Exception => e
    device.device_failed!
    puts "Device status failed ...#{e.message}"
  end
end