# frozen_string_literal: true

require_relative 'lib/truelist/version'

Gem::Specification.new do |spec|
  spec.name = 'truelist'
  spec.version = Truelist::VERSION
  spec.authors = ['Truelist']
  spec.email = ['support@truelist.io']

  spec.summary = 'Ruby SDK for Truelist.io email validation'
  spec.description = 'Pure Ruby client for the Truelist.io email validation API. ' \
                     'Verify email deliverability with zero dependencies. ' \
                     'Works anywhere Ruby runs — no Rails required.'
  spec.homepage = 'https://github.com/Truelist-io-Email-Validation/truelist-ruby'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.chdir(__dir__) do
    Dir['{lib}/**/*', 'LICENSE', 'README.md']
  end

  spec.require_paths = ['lib']
end
