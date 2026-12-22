# frozen_string_literal: true

require "rubygems/credential_store/backends/gcp"
require "bundler"
require "climate_control"
require "fileutils"
require "tmpdir"
require "rbconfig"

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.around do |example|
    Bundler.with_unbundled_env do
      Dir.mktmpdir("rubygems-credential_store-backends-gcp-spec") do |directory|
        @directory = directory
        # An absolute shebang keeps the fake usable when PATH contains nothing else.
        executable = File.join(directory, "gcloud")
        File.write(executable, "#!#{RbConfig.ruby}\n" + File.read(File.join(__dir__, "fixtures/gcloud.rb")))
        File.chmod(0o755, executable)

        environment = ENV.keys.grep(/\A(?:GEM_HOST_|RUBYGEMS_CREDENTIAL_STORE|GCLOUD_TEST_)/).to_h { |key| [key, nil] }
        environment.merge!(
          "BUNDLE_IGNORE_CONFIG" => "true",
          "BUNDLE_CREDENTIAL_STORE" => "gcp",
          "GCLOUD_TEST_TOKEN" => "fake-access-token_123",
          "GCLOUD_TEST_CALLS" => File.join(directory, "calls"),
          "GCLOUD_TEST_FAIL" => nil,
          "PATH" => directory
        )

        ClimateControl.modify(environment) do
          Gem::CredentialStore.reset!
          example.run
        ensure
          Gem::CredentialStore.reset!
        end
      end
    end
  end
end
