# frozen_string_literal: true

require_relative "lib/rubygems/gcp/version"

Gem::Specification.new do |spec|
  spec.name = "rubygems-credential_store-backends-gcp"
  spec.version = Gem::GCP::VERSION
  spec.authors = ["Caius Durling"]
  spec.email = ["dev@caius.name"]

  spec.summary = "Google Cloud CLI backend for the RubyGems credential store"
  spec.description = "Authenticates RubyGems and Bundler to Google Artifact Registry using access tokens from gcloud."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"
  spec.required_rubygems_version = ">= 4.1.0"

  # Uncomment the line below to require MFA for gem pushes.
  # This helps protect your gem from supply chain attacks by ensuring
  # no one can publish a new version without multi-factor authentication.
  # See: https://guides.rubygems.org/mfa-requirement-opt-in/
  spec.metadata["rubygems_mfa_required"] = "true"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .rspec spec/ .github/ .standard.yml])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "open3", ">= 0.1"
  spec.add_dependency "uri", ">= 0.12"

  # For more information and examples about making a new gem, check out our
  # guide at: https://guides.rubygems.org/make-your-own-gem/
end
