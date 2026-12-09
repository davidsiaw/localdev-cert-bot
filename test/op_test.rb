# frozen_string_literal: true

require_relative 'test_helper'

# Runs Op#op_cmd against a fake `op` script on PATH.
class OpTest < Minitest::Test
  include TestHelpers

  def with_fake_op(script)
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'op'), "#!/bin/sh\n#{script}\n", perm: 0o755)
      with_env(TEST_ENV.merge('PATH' => "#{dir}:#{ENV.fetch('PATH')}", 'OP_ACCOUNT' => nil)) do
        yield Op.new
      end
    end
  end

  # `op item create/edit --template` fails with "cannot create an item from
  # template and stdin at the same time" if stdin is a pipe.
  def test_stdin_is_not_a_pipe
    with_fake_op('if [ -p /dev/stdin ]; then echo pipe; else echo not-pipe; fi') do |op|
      assert_equal "not-pipe\n", op.op_cmd('item', 'create')
    end
  end

  def test_passes_args_and_token
    with_fake_op('echo "$OP_SERVICE_ACCOUNT_TOKEN $*"') do |op|
      assert_equal "op-token item list --vault V\n", op.op_cmd('item', 'list', '--vault', 'V')
    end
  end

  def test_raises_with_stderr_on_failure
    with_fake_op('echo "boom" >&2; exit 1') do |op|
      error = assert_raises(RuntimeError) { op.op_cmd('item', 'list') }
      assert_equal 'op failed: boom', error.message
    end
  end

  def test_handles_large_output
    with_fake_op('head -c 200000 /dev/zero | tr "\\0" x; head -c 200000 /dev/zero | tr "\\0" y >&2') do |op|
      assert_equal 200_000, op.op_cmd('item', 'list').size
    end
  end
end
