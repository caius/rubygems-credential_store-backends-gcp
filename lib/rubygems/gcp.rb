# frozen_string_literal: true

require "open3"
require "uri"
require "rubygems/credential_store"
require_relative "gcp/version"

module Gem::GCP
  class Error < StandardError; end

  class Backend
    def self.get(service, account)
      return unless %w[bundler rubygems].include?(service)
      return unless artifact_registry?(service, account)

      output, _stderr, status = Open3.capture3("gcloud", "auth", "print-access-token")
      raise Error, "gcloud auth print-access-token failed; run gcloud auth login" unless status.success?

      token = output.strip
      raise Error, "gcloud returned an empty access token" if token.empty?

      credentials = "oauth2accesstoken:#{token}"
      (service == "bundler") ? credentials : "Basic #{[credentials].pack("m0")}"
    rescue Errno::ENOENT
      raise Error, "gcloud was not found on PATH; install the Google Cloud CLI"
    end

    # Tokens belong to gcloud; this backend cannot persist or revoke them.
    def self.set(_service, _account, _secret)
      false
    end

    def self.delete(_service, _account)
      false
    end

    def self.delete_all(_service)
      false
    end

    def self.artifact_registry?(service, account)
      account = account.to_s
      if service == "bundler"
        account = account.delete_prefix("BUNDLE_").gsub("___", "-").gsub("__", ".").downcase
      end

      # Bundler falls back from a URL to a bare host. Decline that fallback
      # because it loses the scheme and could supply a token to an HTTP source.
      uri = URI.parse(account)
      uri.scheme == "https" && uri.host&.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*-ruby\.pkg\.dev\z/i)
    rescue URI::InvalidURIError
      false
    end
    private_class_method :artifact_registry?
  end
end
