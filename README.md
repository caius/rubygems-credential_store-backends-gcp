# Rubygems::CredentialStore::Backends::GCP

:warning: Nothing works yet.

## Installation

Install the gem and add to the application's Gemfile by executing:

```bash
bundle add rubygems-credential_store-backends-gcp
```

If bundler is not being used to manage dependencies, install the gem by executing:

```bash
gem install rubygems-credential_store-backends-gcp
```

## Usage

ℹ️ Make sure you're running rubygems and/or bundler 4.1 or the credentials store isn't supported.

Make sure `gcloud` cli is installed and authenticated locally - if you're getting auth errors check `gcloud auth login` works for you first.

To setup `bundler` to use it:

```shell
bundle config set credential_store.europe-west2-ruby.pkg.dev gcp
```

The Gemfile can then be scoped to your private registry and the authentication will get picked up automagically and Just Work™ (or should do.)

```ruby
source "https://rubygems.org/"

source "https://REGION-ruby.pkg-dev/PROJECT/REGISTRY" do
  gem "your-gem"
end
```

You can also use it for `gem push`, but not normal downloads.

```sh
RUBYGEMS_CREDENTIAL_STORE=gcp gem push your-gem.gem --host https://REGION-ruby.pkg-dev/PROJECT/REGISTRY`
```

You can enable that permanently by adding `:credential_store: gcp` to your `~/.gemrc`.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
