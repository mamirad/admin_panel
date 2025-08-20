require 'selenium-webdriver'
class BaseService
  def initialize(device:)
    @device = device
  end
  
  private
  attr_reader :device

  def driver
    @driver ||= Selenium::WebDriver.for :chrome, options: setup_options
  end

  def setup_options
    user_data_dir = File.expand_path("~/.config/wa-google-chrome/device-#{device.id}")

    profile_dir   = "profile #{device.id}"

    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--user-data-dir=#{user_data_dir}")
    # options.add_argument("--profile-directory=#{profile_dir}")
    options.add_argument("--headless=new")
    options.add_argument("--window-size=1920,1080")
    options.add_argument("--disable-gpu")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
    options.add_argument("--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.6613.86 Safari/537.36")
    options
  end
end