class QrCodeService < BaseService
  def initialize(device:)
    @device = device
    super
  end
  def call
    wait   = Selenium::WebDriver::Wait.new(timeout: 25)
    driver.get("https://web.whatsapp.com/")
    sleep 20
    if driver.page_source.include?("Linked devices")
      puts "Headless mode is loading a fresh QR "
      qr_element = wait.until do
        el = driver.find_element(css: "canvas[aria-label='Scan this QR code to link a device!']") rescue nil
        el if el && el.displayed?
      end

      qr_png = qr_element.screenshot_as(:png)
      qr_base64 = Base64.strict_encode64(qr_png)
      puts "Please scan the QR code:"
      puts "data:image/png;base64,#{qr_base64}"
      @device.update!(qr_code: "data:image/png;base64,#{qr_base64}")
      wait   = Selenium::WebDriver::Wait.new(timeout: 50)
      # <div class="x1c3i2sq x14ug900 xk82a7y x1sy10c2">Loading your chats</div>
      wait.until do
        driver.find_element(xpath: "//div[contains(text(), 'Loading your chats')]") rescue nil
      end
      puts 'chat loading'
      @device.device_scanned!
      sleep 50
      
      begin
        continue_btn = Selenium::WebDriver::Wait.new(timeout: 50).until do
        driver.find_element(xpath: "//button//div[text()='Continue']") rescue nil
      end
        continue_btn.click if continue_btn
      rescue Selenium::WebDriver::Error::TimeoutError
        puts "⚠️ Continue to Chat button not found, skipping..."
      end
      
      @device.update!(status: "device_linked")

    else
      puts 'QR code not found'
    end
  rescue Exception => e
    puts "Exception #{e.message}"
    @device.update(status: 'device_failed', error: e.message)
  ensure
    driver.quit
  end
end