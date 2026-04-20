require 'open-uri'
require 'nokogiri'
require 'set'

class EmailScrip
  EMAIL_REGEX = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i
  
  def initialize(url, timeout: 10, user_agent: nil)
    @url = url
    @timeout = timeout
    @user_agent = user_agent || 'Mozilla/5.0'
    @emails = Set.new
  end
  
  def extract
    html = fetch_html
    return [] if html.nil?
    
    doc = Nokogiri::HTML(html)
  
     extract_from_text(doc)
    extract_from_mailto_links(doc)
    extract_from_onclick_handlers(doc)
    extract_from_hidden_attributes(doc)
    
    @emails.to_a.sort
 
  end
  
  private
  
  def fetch_html
    URI.open(
      @url,
      'User-Agent' => @user_agent,
      open_timeout: @timeout,
      read_timeout: @timeout
    ).read
  rescue OpenURI::HTTPError => e
    puts "HTTP Error: #{e.message}"
    nil
  rescue Timeout::Error
    puts "Request timed out after #{@timeout} seconds"
    nil
  rescue StandardError => e
    puts "Error fetching URL: #{e.message}"
    nil
  end
  
  def extract_from_text(doc)
    doc.text.scan(EMAIL_REGEX) do |email|
      add_email(email)
    end
  end
  
  def extract_from_mailto_links(doc)
    doc.css('a[href^="mailto:"]').each do |link|
      email = link['href'].sub(/^mailto:/i, '').split(/[?#]/).first
      add_email(email)
    end
  end
  
  def extract_from_onclick_handlers(doc)
    doc.css('[onclick*="@"]').each do |element|
      element['onclick'].scan(EMAIL_REGEX) { |email| add_email(email) }
    end
  end
  
  def extract_from_hidden_attributes(doc)
    doc.css('[data-email], [data-contact]').each do |element|
      [element['data-email'], element['data-contact']].compact.each do |attr|
        attr.scan(EMAIL_REGEX) { |email| add_email(email) }
      end
    end
  end
  
  def add_email(email)
    cleaned = email
      .gsub(/[^\w@.+-]/, '')
      .downcase
      .strip
    
    @emails.add(cleaned) if valid_email?(cleaned)
  end
  
  def valid_email?(email)
    email.match?(EMAIL_REGEX) && email.include?('@')
  end
end

# ---- RUN ----
# extractor = EmailScrip.new(url, timeout: timeout)
# emails = extractor.extract
