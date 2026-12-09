# frozen_string_literal: true

require 'minitest/autorun'
require 'minitest/mock'
require 'tmpdir'
require 'fileutils'
require 'openssl'

require_relative '../lib/config'
require_relative '../lib/cert_store'
require_relative '../lib/certbot'
require_relative '../lib/op'
require_relative '../lib/certbot_cloudflare'

module TestHelpers
  TEST_ENV = {
    'DOMAIN' => 'example.test',
    'CLOUDFLARE_API_TOKEN' => 'cf-token',
    'OP_SERVICE_ACCOUNT_TOKEN' => 'op-token',
    'OP_VAULT' => 'Certificates',
  }.freeze

  # Sets ENV for the duration of a block; nil values unset the key.
  def with_env(vars)
    saved = vars.keys.to_h { |k| [k, ENV.fetch(k, nil)] }
    vars.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
    yield
  ensure
    saved.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
  end

  # Writes a self-signed cert expiring in `days` into <dir>/live/<domain>/.
  def write_cert(dir, domain, days:, serial: 1)
    key = OpenSSL::PKey::EC.generate('prime256v1')
    cert = self_signed_cert(key, domain, days, serial)
    live = File.join(dir, 'live', domain)
    FileUtils.mkdir_p(live)
    File.write(File.join(live, 'fullchain.pem'), cert.to_pem)
    File.write(File.join(live, 'chain.pem'), cert.to_pem)
    File.write(File.join(live, 'privkey.pem'), key.to_pem)
  end

  def self_signed_cert(key, domain, days, serial)
    name = OpenSSL::X509::Name.parse("/CN=#{domain}")
    now = Time.now
    OpenSSL::X509::Certificate.new.tap do |cert|
      cert.version = 2
      cert.serial = serial
      cert.subject = cert.issuer = name
      cert.public_key = key
      cert.not_before = now - 86_400
      cert.not_after = now + (days * 86_400) + 3600
      cert.sign(key, OpenSSL::Digest.new('SHA256'))
    end
  end
end
