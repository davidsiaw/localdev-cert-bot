# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'openssl'

# CertStore — reads cert files from certbot's local storage
class CertStore
  CERT_DIR = '/etc/letsencrypt'
  RENEW_THRESHOLD_DAYS = 30

  def initialize(cert_dir: CERT_DIR)
    @cert_dir = cert_dir
  end

  def cert_path(domain, file)
    "#{@cert_dir}/live/#{domain}/#{file}.pem"
  end

  def save(domain)
    cert_data = load(domain)
    puts 'Certificate files:'
    puts "  fullchain: #{cert_path(domain, 'fullchain')}"
    puts "  privkey:   #{cert_path(domain, 'privkey')}"
    puts "  chain:     #{cert_path(domain, 'chain')}"
    cert_data
  end

  def load(domain)
    {
      fullchain: File.read(cert_path(domain, 'fullchain')).strip,
      privkey: File.read(cert_path(domain, 'privkey')).strip,
      chain: File.read(cert_path(domain, 'chain')).strip,
    }
  rescue Errno::ENOENT => e
    raise "Cert files not found for #{domain}: #{e.message}"
  end

  def days_until_expiry(domain)
    cert = OpenSSL::X509::Certificate.new(File.read(cert_path(domain, 'fullchain')))
    (cert.not_after.to_i - Time.now.to_i) / 86_400
  end

  def needs_renewal?(domain)
    return false unless File.exist?(cert_path(domain, 'fullchain'))

    days_until_expiry(domain) <= RENEW_THRESHOLD_DAYS
  end

  # Upload tracking: a fingerprint of the last cert successfully uploaded to
  # a given 1Password destination, kept on the persistent letsencrypt volume
  # so a failed upload is retried on the next run.
  def uploaded?(domain, cert_data, destination)
    path = upload_marker_path(domain)
    File.exist?(path) && File.read(path).strip == upload_fingerprint(cert_data, destination)
  end

  def mark_uploaded(domain, cert_data, destination)
    path = upload_marker_path(domain)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, upload_fingerprint(cert_data, destination))
  end

  private

  def upload_marker_path(domain)
    "#{@cert_dir}/localdevbot/#{domain}.uploaded"
  end

  def upload_fingerprint(cert_data, destination)
    Digest::SHA256.hexdigest([destination, cert_data[:fullchain]].join("\0"))
  end
end
