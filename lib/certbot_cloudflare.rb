#!/usr/bin/env ruby
# frozen_string_literal: true

# certbot_cloudflare.rb — Main entry point
#
# Operations (first positional arg):
#   renew   - Request/renew wildcard certificates (default)
#   upload  - Upload existing certs from /etc/letsencrypt to 1Password
#   list    - List cert domains known in 1Password
#   revoke  - Revoke existing certificates
#   force-renew - Renew even if the certificate is not yet due

require_relative 'config'
require_relative 'certbot'
require_relative 'op'
require_relative 'cert_store'

# Main entry point for certbot + Cloudflare DNS + 1Password integration
class CertbotCloudflare
  def domain
    Config.domain
  end

  def run(operation)
    dispatch(operation)
  end

  private

  def dispatch(operation)
    actions = {
      'renew' => -> { fetch_and_upload },
      'upload' => -> { upload_existing },
      'list' => -> { list_certs_in_1password },
      'revoke' => -> { revoke_certs },
      'force-renew' => -> { fetch_and_upload(force: true) },
    }
    action = actions[operation]
    action ? action.call : invalid_operation(operation)
  end

  def invalid_operation(operation)
    puts "Unknown operation: #{operation}"
    puts 'Usage: ruby certbot_cloudflare.rb [renew|upload|list|revoke|force-renew]'
    exit 1
  end

  # Uploads only when 1Password doesn't already have this exact cert, so the
  # hourly loop doesn't rewrite the item (and its history) every run.
  def fetch_and_upload(force: false)
    cert_data = fetch_or_renew(force: force)
    if CertStore.new.uploaded?(domain, cert_data, upload_destination)
      puts '=== 1Password already has this certificate, skipping upload ==='
      return
    end

    puts '=== Uploading to 1Password ==='
    upload(cert_data)
  end

  def upload(cert_data)
    Op.new.upload_cert(domain, cert_data)
    CertStore.new.mark_uploaded(domain, cert_data, upload_destination)
    puts '=== Done ==='
  end

  def upload_destination
    "#{Config.op_vault}/#{Config.op_item_name(domain)}"
  end

  def fetch_or_renew(force: false)
    if File.exist?(CertStore.new.cert_path(domain, 'fullchain'))
      cert_data = CertStore.new.load(domain)
      fetch_if_needed(domain, cert_data, force: force)
    else
      puts "=== Fetching wildcard certificate for *.#{domain} ==="
      Certbot.new.fetch_wildcard(force: force)
    end
  end

  def fetch_if_needed(domain, cert_data, force: false)
    if CertStore.new.needs_renewal?(domain) || force
      puts "=== Fetching wildcard certificate for *.#{domain} ==="
      Certbot.new.fetch_wildcard(force: force)
    else
      days = CertStore.new.days_until_expiry(domain)
      puts "=== Certificate valid for #{days} more days, skipping renewal ==="
      cert_data
    end
  end

  def upload_existing
    puts '=== Uploading existing certs to 1Password ==='
    upload(CertStore.new.load(domain))
  end

  def list_certs_in_1password
    puts '=== Certificates in 1Password ==='
    Op.new.list_certs
    puts '=== Done ==='
  end

  def revoke_certs
    puts "=== Revoking certificates for *.#{domain} ==="
    Certbot.new.revoke_wildcard
    puts '=== Done ==='
  end
end

# --- CLI ---
CertbotCloudflare.new.run(ARGV[0] || 'renew') if $PROGRAM_NAME == __FILE__
