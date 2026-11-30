require "test_helper"
require "net/http"
require "playwright"
require "puma"
require "socket"

class ApplicationSystemTestCase < ActiveSupport::TestCase
  include Rails.application.routes.url_helpers

  self.use_transactional_tests = false

  def setup
    super
    start_rails_server
    start_playwright
  end

  def teardown
    begin
      stop_playwright
      stop_rails_server
    ensure
      super
    end
  end

  private

  def start_rails_server
    host = "127.0.0.1"
    socket = TCPServer.new(host, 0)
    port = socket.addr[1]
    socket.close

    @base_url = "http://#{host}:#{port}"
    @server = Puma::Server.new(Rails.application, Puma::Events.new)
    @server.add_tcp_listener(host, port)
    @server_thread = Thread.new { @server.run }

    wait_until_server_is_ready
  end

  def wait_until_server_is_ready
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 10
    uri = URI("#{@base_url}/up")

    loop do
      response = Net::HTTP.get_response(uri)
      return if response.is_a?(Net::HTTPSuccess)
      raise "Rails test server returned #{response.code} for /up"
    rescue Errno::ECONNREFUSED, Errno::ECONNRESET
      raise "Rails test server did not start at #{@base_url}" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline

      sleep 0.05
    end
  end

  def start_playwright
    cli_path = ENV.fetch("PLAYWRIGHT_CLI_EXECUTABLE_PATH", Rails.root.join("node_modules/.bin/playwright-core").to_s)
    @playwright_execution = Playwright.create(playwright_cli_executable_path: cli_path)
    @browser = @playwright_execution.playwright.chromium.launch(headless: true)
    @browser_context = @browser.new_context
    @page = @browser_context.new_page
    @browser_console_messages = []
    @page.on("console", ->(message) { @browser_console_messages << message.text })
    @page.on("pageerror", ->(error) { @browser_console_messages << error.message })
  end

  def stop_playwright
    @browser_context&.close
    @browser&.close
    @playwright_execution&.stop
  end

  def stop_rails_server
    @server&.stop(true)
    @server_thread&.join
  end

  def visit(path)
    @page.goto(URI.join(@base_url, path).to_s)
  end
end
