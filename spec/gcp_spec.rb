# frozen_string_literal: true

require "spec_helper"
require "base64"

RSpec.describe "GCP credential store" do
  let(:url) { "https://europe-west2-ruby.pkg.dev/my-project/private-gems/" }
  let(:account) { Bundler::Settings.key_for(url) }

  it "loads by the backend name and returns Bundler username/password credentials" do
    store = Gem::CredentialStore.for("gcp", service: "bundler")

    expect(store.get(account)).to eq("oauth2accesstoken:fake-access-token_123")
  end

  it "returns an HTTP Basic authorization value for RubyGems API commands" do
    header = Gem::CredentialStore.for("gcp").get(url)

    scheme, encoded = header.split(" ", 2)
    expect(scheme).to eq("Basic")
    expect(Base64.strict_decode64(encoded)).to eq("oauth2accesstoken:fake-access-token_123")
  end

  it "ignores unrelated hosts, lookalike domains, insecure URLs, and non-host accounts" do
    [
      "https://rubygems.org/",
      "https://europe-west2-ruby.pkg.dev.attacker.example/",
      "https://attacker.example/europe-west2-ruby.pkg.dev/",
      "https://europe-west2-python.pkg.dev/",
      "http://europe-west2-ruby.pkg.dev/",
      "europe-west2-ruby.pkg.dev",
      "rubygems_api_key"
    ].each do |value|
      expect(Gem::GCP::Backend.get("rubygems", value)).to be_nil
      expect(Gem::GCP::Backend.get("bundler", Bundler::Settings.key_for(value))).to be_nil
    end
    expect(Gem::GCP::Backend.get("rubygems", "https://[invalid")).to be_nil
    expect(Gem::GCP::Backend.get("bundler", "BUNDLE_HTTPS://[INVALID")).to be_nil
    expect(Gem::GCP::Backend.get("other", url)).to be_nil
    expect(File.exist?(ENV.fetch("GCLOUD_TEST_CALLS"))).to be(false)
  end

  it "does not return stdout or expose diagnostics when gcloud fails" do
    ENV["GCLOUD_TEST_FAIL"] = "true"

    expect { Gem::GCP::Backend.get("bundler", account) }.to raise_error(Gem::GCP::Error) { |error|
      expect(error.message).to include("gcloud auth login")
      expect(error.message).not_to include(ENV.fetch("GCLOUD_TEST_TOKEN"), "sensitive-output")
    }
  end

  it "rejects an empty token" do
    ENV["GCLOUD_TEST_TOKEN"] = "  \n"

    expect { Gem::GCP::Backend.get("bundler", account) }.to raise_error(Gem::GCP::Error, /empty access token/)
  end

  it "explains how to recover when gcloud is missing" do
    FileUtils.rm(File.join(@directory, "gcloud"))

    expect { Gem::GCP::Backend.get("bundler", account) }.to raise_error(Gem::GCP::Error, /install the Google Cloud CLI/)
  end

  it "reports failed reads through the RubyGems credential-store contract" do
    ENV["GCLOUD_TEST_FAIL"] = "true"
    warnings = []
    Gem::CredentialStore.warn_handler = ->(message) { warnings << message }
    store = Gem::CredentialStore.for("gcp", service: "bundler")

    expect(store.get(account)).to be_nil
    expect(store.read_failed?(account)).to be(true)
    expect(warnings.join).to include("gcloud auth login")
    expect(warnings.join).not_to include("sensitive-output")
  end

  it "uses RubyGems' per-process cache and fetches a new token for a new store" do
    store = Gem::CredentialStore.for("gcp", service: "bundler")
    expect(store.get(account)).to eq("oauth2accesstoken:fake-access-token_123")

    ENV["GCLOUD_TEST_TOKEN"] = "replacement-token"
    expect(store.get(account)).to eq("oauth2accesstoken:fake-access-token_123")
    expect(File.readlines(ENV.fetch("GCLOUD_TEST_CALLS")).size).to eq(1)

    Gem::CredentialStore.reset!
    expect(Gem::CredentialStore.for("gcp", service: "bundler").get(account)).to eq("oauth2accesstoken:replacement-token")
  end

  it "declines writes and revocation rather than claiming to change gcloud's session" do
    store = Gem::CredentialStore.for("gcp", service: "bundler")

    expect(store.set(account, "another:password")).to be(false)
    expect(store.delete(account)).to be(false)
    expect(store.delete_all).to be(false)
    expect(store.list).to be_nil
    expect(File.exist?(ENV.fetch("GCLOUD_TEST_CALLS"))).to be(false)
  end
end
