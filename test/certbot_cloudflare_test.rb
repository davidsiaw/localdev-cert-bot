# frozen_string_literal: true

require_relative 'test_helper'

class CertbotCloudflareTest < Minitest::Test
  include TestHelpers

  DOMAIN = TEST_ENV['DOMAIN']

  # Records uploads; can be told to fail.
  class FakeOp
    attr_reader :uploads
    attr_accessor :failing

    def initialize
      @uploads = []
    end

    def upload_cert(domain, cert_data)
      raise 'op failed: 1Password unavailable' if failing

      @uploads << [domain, cert_data]
    end
  end

  # Simulates certbot issuing a fresh cert into the store directory.
  class FakeCertbot
    attr_reader :calls

    def initialize(test, dir)
      @test = test
      @dir = dir
      @calls = []
    end

    def fetch_wildcard(force: false)
      @calls << { force: force }
      @test.write_cert(@dir, DOMAIN, days: 90, serial: 100 + @calls.size)
      CertStore.new(cert_dir: @dir).load(DOMAIN)
    end
  end

  def setup
    @dir = Dir.mktmpdir
    @op = FakeOp.new
    @certbot = FakeCertbot.new(self, @dir)
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def run_op(operation)
    store = CertStore.new(cert_dir: @dir)
    with_env(TEST_ENV) do
      CertStore.stub(:new, store) do
        Op.stub(:new, @op) do
          Certbot.stub(:new, @certbot) do
            capture_io { CertbotCloudflare.new.run(operation) }
          end
        end
      end
    end
  end

  def test_valid_cert_is_uploaded_once_then_skipped
    write_cert(@dir, DOMAIN, days: 60)

    run_op('renew')
    run_op('renew')

    assert_empty @certbot.calls
    assert_equal 1, @op.uploads.size
  end

  def test_failed_upload_is_retried_next_run
    write_cert(@dir, DOMAIN, days: 60)

    @op.failing = true
    assert_raises(RuntimeError) { run_op('renew') }
    @op.failing = false
    run_op('renew')

    assert_equal 1, @op.uploads.size
  end

  def test_expiring_cert_is_renewed_and_uploaded
    write_cert(@dir, DOMAIN, days: 60)
    run_op('renew')
    write_cert(@dir, DOMAIN, days: 10, serial: 2)

    run_op('renew')

    assert_equal [{ force: false }], @certbot.calls
    assert_equal 2, @op.uploads.size
    assert_equal File.read(File.join(@dir, 'live', DOMAIN, 'fullchain.pem')).strip, @op.uploads.last[1][:fullchain]
  end

  def test_missing_cert_is_fetched
    run_op('renew')

    assert_equal 1, @certbot.calls.size
    assert_equal 1, @op.uploads.size
  end

  def test_force_renew_fetches_and_uploads
    write_cert(@dir, DOMAIN, days: 60)
    run_op('renew')

    run_op('force-renew')

    assert_equal [{ force: true }], @certbot.calls
    assert_equal 2, @op.uploads.size
  end

  def test_upload_command_always_uploads
    write_cert(@dir, DOMAIN, days: 60)

    run_op('upload')
    run_op('upload')

    assert_equal 2, @op.uploads.size
  end

  def test_changing_item_name_triggers_upload
    write_cert(@dir, DOMAIN, days: 60)
    run_op('renew')

    with_env('OP_ITEM_NAME' => 'renamed item') { run_op('renew') }

    assert_equal 2, @op.uploads.size
  end
end
