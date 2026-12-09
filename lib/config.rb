# frozen_string_literal: true

# Config — reads all required ENV variables
#
# Blank values ("" or whitespace) count as unset, since env files and compose
# `${VAR}` substitutions produce empty strings for missing values.
module Config
  def self.env(key, required: true, default: nil)
    val = ENV.fetch(key, nil)
    val = default if val.nil? || val.strip.empty?
    raise "ENV['#{key}'] is required but not set" if required && val.nil?

    val
  end

  def self.cloudflare_api_token
    env('CLOUDFLARE_API_TOKEN')
  end

  def self.domain
    env('DOMAIN')
  end

  def self.op_token
    env('OP_SERVICE_ACCOUNT_TOKEN', required: false) || env('OP_TOKEN', required: false)
  end

  def self.op_account
    env('OP_ACCOUNT', required: false)
  end

  def self.op_vault
    env('OP_VAULT', required: false, default: 'Certificates')
  end

  def self.op_item_name(domain)
    env('OP_ITEM_NAME', required: false, default: "#{domain} wildcard certs")
  end

  def self.email
    env('CERTBOT_EMAIL', required: false, default: "admin@#{domain}")
  end

  def self.agree_tos?
    env('CERTBOT_AGREE', required: false, default: 'true') == 'true'
  end

  def self.staging?
    env('LE_STAGING', required: false, default: 'false') == 'true'
  end
end
