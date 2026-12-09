# frozen_string_literal: true

# Certbot — wraps certbot CLI for Cloudflare DNS validation
class Certbot
  CERT_DIR = '/etc/letsencrypt'

  def domain
    Config.domain
  end

  def email
    Config.email
  end

  def cli(force: false)
    args = %w[
      certbot certonly --non-interactive
      --dns-cloudflare --dns-cloudflare-credentials /tmp/cf.ini
      --dns-cloudflare-propagation-seconds 60
      --work-dir /tmp/certbot-work --logs-dir /tmp/certbot-logs
    ]
    args << '--agree-tos' if Config.agree_tos?
    args << '--staging' if Config.staging?
    args << '--force-renewal' if force
    args + ['--cert-name', domain, '--email', email, '--domain', "*.#{domain}", '--domain', domain]
  end

  def write_cf_ini
    ini = <<~INI
      dns_cloudflare_api_token = #{Config.cloudflare_api_token}
    INI
    File.write('/tmp/cf.ini', ini, perm: 0o600)
    File.chmod(0o600, '/tmp/cf.ini')
  end

  def fetch_wildcard(force: false)
    write_cf_ini

    cmd = cli(force: force)
    puts "Running: #{cmd.join(' ')}"
    system(*cmd) || raise('certbot failed')

    CertStore.new.save(domain)
  end

  def revoke_wildcard
    cert_path = "#{CERT_DIR}/live/#{domain}/fullchain.pem"
    raise "Cert not found at #{cert_path}" unless File.exist?(cert_path)

    args = ['certbot', 'revoke', '--cert-path', cert_path, '--non-interactive']
    args << '--staging' if Config.staging?
    system(*args) || raise('certbot revoke failed')

    puts 'Certificate revoked.'
  end
end
