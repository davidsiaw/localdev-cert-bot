# frozen_string_literal: true

require_relative 'test_helper'

# Blank env vars (e.g. `OP_ITEM_NAME=` in an env file, or an unset `${VAR}`
# in compose) must behave as if unset.
class ConfigTest < Minitest::Test
  include TestHelpers

  BLANK = {
    'CERTBOT_EMAIL' => '',
    'OP_ITEM_NAME' => '',
    'OP_ACCOUNT' => '',
    'OP_VAULT' => '',
    'OP_SERVICE_ACCOUNT_TOKEN' => '',
    'OP_TOKEN' => '',
  }.freeze

  def with_blank_env(&)
    with_env(TEST_ENV.merge(BLANK), &)
  end

  def test_blank_optional_vars_fall_back_to_defaults
    with_blank_env do
      assert_equal 'admin@example.test', Config.email
      assert_equal 'example.test wildcard certs', Config.op_item_name('example.test')
      assert_equal 'Certificates', Config.op_vault
      assert_nil Config.op_account
      assert_nil Config.op_token
    end
  end

  def test_blank_flags_use_defaults
    with_env(TEST_ENV.merge('CERTBOT_AGREE' => '', 'LE_STAGING' => '')) do
      assert_predicate Config, :agree_tos?
      refute_predicate Config, :staging?
    end
  end

  def test_whitespace_only_counts_as_blank
    with_env(TEST_ENV.merge('OP_ITEM_NAME' => '  ')) do
      assert_equal 'example.test wildcard certs', Config.op_item_name('example.test')
    end
  end

  def test_blank_required_var_raises
    with_env(TEST_ENV.merge('DOMAIN' => '')) do
      error = assert_raises(RuntimeError) { Config.domain }
      assert_match(/DOMAIN/, error.message)
    end
  end

  def test_op_token_falls_back_to_op_token_when_service_account_token_blank
    with_env(TEST_ENV.merge('OP_SERVICE_ACCOUNT_TOKEN' => '', 'OP_TOKEN' => 'legacy')) do
      assert_equal 'legacy', Config.op_token
    end
  end

  def test_set_values_are_used
    with_env(TEST_ENV.merge('OP_ITEM_NAME' => 'My certs', 'OP_ACCOUNT' => 'acme')) do
      assert_equal 'My certs', Config.op_item_name('example.test')
      assert_equal 'acme', Config.op_account
    end
  end
end
