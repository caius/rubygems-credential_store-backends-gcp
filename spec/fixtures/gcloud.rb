# frozen_string_literal: true

abort "unexpected gcloud arguments: #{ARGV.inspect}" unless ARGV == %w[auth print-access-token]

File.open(ENV.fetch("GCLOUD_TEST_CALLS"), "a") { |file| file.puts "called" }
warn "diagnostic containing sensitive-output" if ENV["GCLOUD_TEST_FAIL"]
print ENV.fetch("GCLOUD_TEST_TOKEN")
print "\n"
exit(ENV["GCLOUD_TEST_FAIL"] ? 1 : 0)
