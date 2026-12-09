# frozen_string_literal: true

require_relative 'test_helper'

class CertbotTest < Minitest::Test
  include TestHelpers

  def cli(force: false, **env)
    with_env(TEST_ENV.merge('LE_STAGING' => nil, 'CERTBOT_EMAIL' => nil).merge(env)) do
      Certbot.new.cli(force: force)
    end
  end

  def test_pins_cert_name_to_domain
    args = cli
    assert_equal 'example.test', args[args.index('--cert-name') + 1]
  end

  def test_requests_wildcard_and_apex
    args = cli
    domains = args.each_index.select { |i| args[i] == '--domain' }.map { |i| args[i + 1] }
    assert_equal ['*.example.test', 'example.test'], domains
  end

  def test_default_email
    args = cli
    assert_equal 'admin@example.test', args[args.index('--email') + 1]
  end

  def test_force_and_staging_flags
    refute_includes cli, '--force-renewal'
    refute_includes cli, '--staging'
    assert_includes cli(force: true), '--force-renewal'
    assert_includes cli('LE_STAGING' => 'true'), '--staging'
  end
end
