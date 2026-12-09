# frozen_string_literal: true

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
  #
  # stdin is /dev/null rather than a pipe (as Open3.capture3 would give):
  # `op item create/edit` treats piped stdin as a JSON template and refuses
  # to combine it with --template.
  def op_cmd(*args)
    args += ['--account', @account] if @account
    env = { 'OP_SERVICE_ACCOUNT_TOKEN' => @token }
    stdout, stderr, status = run(env, 'op', *args)
    raise "op failed: #{stderr.strip}" unless status.success?

    stdout
  end

  private

  def run(env, *cmd)
    out_r, out_w = IO.pipe
    err_r, err_w = IO.pipe
    pid = Process.spawn(env, *cmd, in: File::NULL, out: out_w, err: err_w)
    [out_w, err_w].each(&:close)
    readers = [out_r, err_r].map { |io| Thread.new { io.read } }
    _, status = Process.wait2(pid)
    [*readers.map(&:value), status]
  ensure
    [out_r, err_r, out_w, err_w].each { |io| io&.close unless io&.closed? }
  end
end
