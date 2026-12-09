# frozen_string_literal: true

require_relative 'test_helper'

class CertStoreTest < Minitest::Test
  include TestHelpers

  DOMAIN = 'example.test'
  DEST = 'Certificates/example.test wildcard certs'

  def setup
    @dir = Dir.mktmpdir
    @store = CertStore.new(cert_dir: @dir)
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def test_no_renewal_needed_when_cert_missing
    refute @store.needs_renewal?(DOMAIN)
  end

  def test_renewal_needed_within_threshold
    write_cert(@dir, DOMAIN, days: 10)
    assert @store.needs_renewal?(DOMAIN)
  end

  def test_renewal_not_needed_outside_threshold
    write_cert(@dir, DOMAIN, days: 60)
    refute @store.needs_renewal?(DOMAIN)
    assert_equal 60, @store.days_until_expiry(DOMAIN)
  end

  def test_load_reads_pem_files
    write_cert(@dir, DOMAIN, days: 60)
    data = @store.load(DOMAIN)
    assert_match(/BEGIN CERTIFICATE/, data[:fullchain])
    assert_match(/BEGIN CERTIFICATE/, data[:chain])
    assert_match(/PRIVATE KEY/, data[:privkey])
  end

  def test_load_raises_when_missing
    error = assert_raises(RuntimeError) { @store.load(DOMAIN) }
    assert_match(/Cert files not found/, error.message)
  end

  def test_uploaded_tracks_cert_and_destination
    write_cert(@dir, DOMAIN, days: 60)
    data = @store.load(DOMAIN)
    refute @store.uploaded?(DOMAIN, data, DEST)

    @store.mark_uploaded(DOMAIN, data, DEST)
    assert @store.uploaded?(DOMAIN, data, DEST)
    refute @store.uploaded?(DOMAIN, data, 'Other/item'), 'a different 1Password item needs its own upload'

    write_cert(@dir, DOMAIN, days: 90, serial: 2)
    refute @store.uploaded?(DOMAIN, @store.load(DOMAIN), DEST), 'a renewed cert needs uploading'
  end
end
