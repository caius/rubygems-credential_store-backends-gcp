# frozen_string_literal: true

require "spec_helper"
require "base64"
require "timeout"
require "webrick"
require "rubygems/remote_fetcher"
require "rubygems/commands/push_command"
require "rubygems/package"

RSpec.describe "HTTP authentication" do
  let(:url) { "https://europe-west2-ruby.pkg.dev/my-project/private-gems/" }

  # Only the connection destination changes. RubyGems still builds, serializes,
  # and sends the request for the original registry URI over a real TCP socket.
  def capture_request
    ready = Queue.new
    requests = Queue.new
    server = WEBrick::HTTPServer.new(
      BindAddress: "127.0.0.1",
      Port: 0,
      Logger: WEBrick::Log.new(File::NULL, WEBrick::Log::FATAL),
      AccessLog: [],
      RequestTimeout: 5,
      StartCallback: -> { ready << true }
    )
    server.mount_proc("/") do |request, response|
      requests << request
      response.body = "OK"
    end
    thread = Thread.new { server.start }
    Timeout.timeout(5) { ready.pop }

    connection = Gem::Net::HTTP.new("127.0.0.1", server.config[:Port], nil)
    connection.read_timeout = 5
    pool = Object.new
    pool.define_singleton_method(:checkout) { connection.start }
    pool.define_singleton_method(:checkin) { |client| client.finish }
    transport = ->(uri, request_class, last_modified = nil, &block) do
      Gem::Request.new(uri, request_class, last_modified, pool).fetch(&block)
    end

    allow(Gem::RemoteFetcher.fetcher).to receive(:request, &transport)
    yield
    requests.pop(true)
  ensure
    server&.shutdown
    thread&.value
  end

  def expect_basic_auth(request, credentials)
    header = request["authorization"]
    expect(header).not_to be_nil
    scheme, encoded = header.split(" ", 2)
    expect(scheme).to eq("Basic")
    expect(Base64.strict_decode64(encoded)).to eq(credentials)
  end

  it "sends the gcloud credentials on a Bundler source request" do
    request = capture_request do
      allow(Bundler).to receive(:settings).and_return(Bundler::Settings.new(@directory))
      remote = Bundler::Source::Rubygems::Remote.new(Gem::URI(url))
      expect(remote.anonymized_uri.to_s).to eq(url)
      response = Gem::RemoteFetcher.fetcher.request(Gem::URI("#{remote.uri}versions"), Gem::Net::HTTP::Get)
      expect(response.body).to eq("OK")
    end

    expect(request.request_line.chomp).to eq("GET /my-project/private-gems/versions HTTP/1.1")
    expect_basic_auth request, "oauth2accesstoken:fake-access-token_123"
  end

  it "preserves explicit Bundler source credentials" do
    request = capture_request do
      allow(Bundler).to receive(:settings).and_return(Bundler::Settings.new(@directory))
      remote = Bundler::Source::Rubygems::Remote.new(Gem::URI(url.sub("https://", "https://explicit:password@")))
      Gem::RemoteFetcher.fetcher.request(Gem::URI("#{remote.uri}versions"), Gem::Net::HTTP::Get)
    end

    expect_basic_auth request, "explicit:password"
  end

  it "does not supply credentials to an HTTP source through Bundler's host fallback" do
    settings = Bundler::Settings.new(@directory)

    expect(settings.credentials_for(Gem::URI(url.sub("https:", "http:")))).to be_nil
    expect(File.exist?(ENV.fetch("GCLOUD_TEST_CALLS"))).to be(false)
  end

  it "sends HTTP Basic authentication on an actual RubyGems push request" do
    specification = Gem::Specification.new do |spec|
      spec.name = "private-example"
      spec.version = "1.0.0"
      spec.summary = "Offline authentication fixture"
      spec.authors = ["Example"]
    end
    package = File.join(@directory, "private-example-1.0.0.gem")
    Gem::DefaultUserInteraction.use_ui(Gem::SilentUI.new) do
      Gem::Package.build(specification, true, false, package)
    end
    config = Gem::ConfigFile.new(["--norc"])
    config.credential_store = "gcp"

    request = capture_request do
      allow(Gem).to receive(:configuration).and_return(config)
      command = Gem::Commands::PushCommand.new
      command.handle_options(["--host", url.chomp("/"), package])
      Gem::DefaultUserInteraction.use_ui(Gem::SilentUI.new) { command.execute }
    end

    expect(request.request_line.chomp).to eq("POST /my-project/private-gems/api/v1/gems HTTP/1.1")
    expect_basic_auth request, "oauth2accesstoken:fake-access-token_123"
  end
end
