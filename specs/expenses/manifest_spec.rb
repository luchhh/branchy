# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/expenses/manifest"

class ExpensesManifestTest < Minitest::Test
  def manifest
    Expenses::Manifest.new
  end

  # --- variables ---

  def test_variables_returns_array
    assert_instance_of Array, manifest.variables
  end

  def test_variables_are_variable_definitions
    manifest.variables.each do |v|
      assert_instance_of Workflow::Manifest::VariableDefinition, v
    end
  end

  def test_variables_include_amount_cents
    assert_includes manifest.variables.map(&:name), "amount_cents"
  end

  def test_amount_cents_is_number
    var = manifest.variables.find { |v| v.name == "amount_cents" }
    refute_nil var
    assert_equal :number, T.must(var).type
  end

  def test_variables_include_amount
    assert_includes manifest.variables.map(&:name), "amount"
  end

  def test_variables_include_category
    assert_includes manifest.variables.map(&:name), "category"
  end

  def test_variables_include_submitted_by
    assert_includes manifest.variables.map(&:name), "submitted_by"
  end

  # --- handlers ---

  def test_handlers_returns_hash
    assert_instance_of Hash, manifest.handlers
  end

  def test_auto_approve_registered
    assert manifest.handlers.key?("auto_approve")
  end

  def test_manual_review_registered
    assert manifest.handlers.key?("manual_review")
  end

  def test_notify_rejection_registered
    assert manifest.handlers.key?("notify_rejection")
  end

  def test_all_handlers_are_handler_subclasses
    manifest.handlers.each_value do |klass|
      assert klass < Workflow::Handler, "#{klass} should be a subclass of Workflow::Handler"
    end
  end

  # --- prepare_context ---

  def test_prepare_context_passes_through_original_keys
    payload = { "expense_id" => "exp_001", "amount_cents" => 15_000,
                "category" => "travel", "submitted_by" => "alice@acme.com" }
    ctx = manifest.prepare_context(payload)
    assert_equal "exp_001",        ctx["expense_id"]
    assert_equal 15_000,           ctx["amount_cents"]
    assert_equal "travel",         ctx["category"]
    assert_equal "alice@acme.com", ctx["submitted_by"]
  end

  def test_prepare_context_adds_amount_in_dollars
    payload = { "expense_id" => "exp_001", "amount_cents" => 15_000,
                "category" => "travel", "submitted_by" => "alice@acme.com" }
    ctx = manifest.prepare_context(payload)
    assert_equal 150.0, ctx["amount"]
  end

  def test_prepare_context_zero_amount
    payload = { "expense_id" => "exp_002", "amount_cents" => 0,
                "category" => "other", "submitted_by" => "bob@acme.com" }
    ctx = manifest.prepare_context(payload)
    assert_equal 0.0, ctx["amount"]
  end

  def test_prepare_context_does_not_mutate_original_payload
    payload = { "expense_id" => "exp_003", "amount_cents" => 5_000,
                "category" => "meals", "submitted_by" => "carol@acme.com" }
    manifest.prepare_context(payload)
    refute payload.key?("amount"), "prepare_context should not mutate the original payload"
  end
end
