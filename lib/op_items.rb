# frozen_string_literal: true

require 'tempfile'

# Op — 1Password item operations
class Op
  # Upload certificate data to an API Credential item in 1Password
  # Fields: fullchain (fullchain.pem), privkey (privkey.pem), chain (chain.pem)
  def upload_cert(domain, cert_data)
    item_name = Config.op_item_name(domain)
    existing = find_item(domain)
    with_template(item_name, cert_data) do |template_path|
      existing ? update(item_name, existing, template_path) : create(item_name, template_path)
    end
    puts "Certificate uploaded to 1Password: #{item_name}"
  end

  # List certificate (API Credential) items in the vault
  def list_certs
    vault = Config.op_vault
    items = list_items(vault).select { |item| item['category'] == 'API_CREDENTIAL' }
    if items.empty?
      puts "No certificates found in vault '#{vault}'"
    else
      items.each do |item|
        puts "  - #{item['title']} (updated: #{item['updated_at'] || 'N/A'})"
      end
    end
  end

  private

  def list_items(vault)
    JSON.parse(op_cmd('item', 'list', '--format', 'json', '--vault', vault))
  end

  # Writes the item template to a private temp file (0600), yields its
  # path, and always deletes it afterwards.
  def with_template(item_name, cert_data)
    file = Tempfile.new(['op-template', '.json'])
    file.write({ 'title' => item_name, 'fields' => fields(cert_data) }.to_json)
    file.close
    yield file.path
  ensure
    file&.close!
  end

  def fields(cert_data)
    %i[fullchain privkey chain].map do |field|
      { 'id' => field.to_s, 'type' => 'concealed', 'label' => field.to_s, 'value' => cert_data[field] }
    end
  end

  def update(item_name, existing, template_path)
    puts "Updating existing item: #{item_name} (id: #{existing['id']})"
    op_cmd('item', 'edit', existing['id'], '--vault', Config.op_vault, "--template=#{template_path}")
  end

  def create(item_name, template_path)
    puts "Creating new item: #{item_name}"
    op_cmd('item', 'create', '--category=API Credential', '--vault', Config.op_vault,
           "--template=#{template_path}")
  end

  def find_item(domain)
    item_name = Config.op_item_name(domain)
    list_items(Config.op_vault).find { |item| item['title'] == item_name }
  end
end
