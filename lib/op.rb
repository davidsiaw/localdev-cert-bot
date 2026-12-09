# frozen_string_literal: true

require 'open3'
require 'json'
require_relative 'op_items'

# Op — 1Password CLI integration
class Op
  def initialize
    @token = Config.op_token
    raise '1Password token not set' if @token.nil? || @token.empty?

    @account = Config.op_account
  end

  # Runs `op` without a shell; the token is passed via the environment
  # so it never appears in the process list.
  def op_cmd(*args)
    args += ['--account', @account] if @account
    env = { 'OP_SERVICE_ACCOUNT_TOKEN' => @token }
    stdout, stderr, status = Open3.capture3(env, 'op', *args, stdin_data: '')
    raise "op failed: #{stderr.strip}" unless status.success?

    stdout
  end
end
