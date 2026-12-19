# frozen_string_literal: true

require "open3"

RSpec.describe "Lambda handler" do
  it "serves an HTTP API request on a cold start" do
    # Start without the libraries that RSpec and Rack::Test preload.
    script = <<~'RUBY'
      require_relative "app"
      event = {
        "version" => "2.0", "rawPath" => "/", "rawQueryString" => "",
        "headers" => { "host" => "localhost", "x-forwarded-port" => "443" },
        "requestContext" => {
          "stage" => "$default", "domainName" => "localhost",
          "http" => { "method" => "GET", "path" => "/", "protocol" => "HTTP/1.1",
                      "sourceIp" => "127.0.0.1" }
        }
      }
      context = Struct.new(:aws_request_id, :function_name).new("test", "this-day")
      response = handler(event: event, context: context)
      abort response.inspect unless response[:statusCode] == 200 && !response[:body].empty?
    RUBY

    TestDatabaseHelper.build_test_db.close
    output, status = Open3.capture2e(
      { "THIS_DAY_DB_PATH" => TestDatabaseHelper::TEST_DB_PATH, "BUNDLE_WITHOUT" => "development:test" },
      RbConfig.ruby, "-e", script, chdir: File.expand_path("../..", __dir__)
    )
    expect(status).to be_success, output
  end
end
