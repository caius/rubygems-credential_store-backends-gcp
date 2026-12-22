# frozen_string_literal: true

require "rubygems/gcp"

Gem::CredentialStore.register_backend("gcp", Gem::GCP::Backend)
