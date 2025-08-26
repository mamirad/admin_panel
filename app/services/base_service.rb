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
    # "/home/deploy/wa_sms/wa_sessions/device-#{device.id}"
    user_data_dir = File.expand_path("~/.config/wa-google-chrome/device-#{device.id}")

    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--user-data-dir=#{user_data_dir}")
    options.add_argument("--headless=new")
    options.add_argument("--window-size=#{rand(1200..1920)},#{rand(800..1080)}")
    options.add_argument("--disable-gpu")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument('--no-sandbox')
    options.add_argument("--user-agent=#{random_user_agent}")
    # options.add_argument("--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.6613.86 Safari/537.36")
    
    # Core anti-detection
    options.add_argument('--disable-blink-features=AutomationControlled')

    # Behavior arguments (mimic human browser)
    options.add_argument('--disable-web-security')
    options.add_argument('--allow-running-insecure-content')
    options.add_argument('--hide-scrollbars')
    options.add_argument('--disable-notifications')
    options.add_argument('--disable-popup-blocking')
    options.add_argument('--ignore-certificate-errors')

    options
  end

  def random_user_agent
    user_agents = [
      # Chrome on Windows
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.6613.86 Safari/537.36', 
      
      # Chrome on Mac
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.6613.86 Safari/537.36',
      
      # Firefox on Windows
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:89.0) Gecko/20100101 Firefox/89.0',
      
      # Safari on Mac
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.1.1 Safari/605.1.15'
    ]
  
    user_agents.sample
  end

  def human_delay(min = 0.5, max = 2.0)
    sleep(rand(min..max))
  end

  def human_click(element)
    offset_x = rand(-3..3)
    offset_y = rand(-3..3)
  
    # Perform the movement
    driver.action.move_to(element, offset_x, offset_y).perform
  
    # Add delay
    sleep(rand(0.1..0.4))
  
    # Perform the click
    driver.action.click.perform
  
    human_delay(0.2, 0.8)
  end

  def human_type(element, text)
    text.each_char do |char|
      element.send_keys(char)
      sleep(rand(0.05..0.25)) # simulate human typing
    end
  end

  def human_scroll(times = 1)
    times.times do
      driver.execute_script("window.scrollBy(0, #{rand(50..200)})")
      human_delay(0.2, 1.0)
    end
  end

  def human_mouse_wiggle
    actions = driver.action
    body = driver.find_element(:tag_name, "body")

    # Move to body first (safe anchor)
    actions.move_to(body, 0, 0).perform

    # Small random wiggle inside viewport
    x = rand(10..50)
    y = rand(10..50)
    actions.move_by(x, y).perform

    human_delay(0.1, 0.3)
  end
end