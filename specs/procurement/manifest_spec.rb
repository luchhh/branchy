# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/procurement/manifest"

class ProcurementManifestTest < Minitest::Test
  def manifest
    Procurement::Manifest.new
  end

  def base_payload(requester: "manager@globex.com")
    { "purchase_id" => "pur_001", "amount_cents" => 35_000,
      "requester" => requester, "category" => "equipment" }
  end

  # --- variables ---

  def test_variables_returns_array
    assert_instance_of Array, manifest.variables
  end

  def test_variables_include_amount_cents
    assert_includes manifest.variables.map(&:name), "amount_cents"
  end

  def test_variables_include_amount
    assert_includes manifest.variables.map(&:name), "amount"
  end

  def test_variables_include_is_executive
    assert_includes manifest.variables.map(&:name), "is_executive"
  end

  def test_is_executive_is_boolean
    var = manifest.variables.find { |v| v.name == "is_executive" }
    refute_nil var
    assert_equal :boolean, T.must(var).type
  end

  # --- handlers ---

  def test_auto_approve_registered
    assert manifest.handlers.key?("auto_approve")
  end

  def test_require_document_registered
    assert manifest.handlers.key?("require_document")
  end

  def test_manual_review_registered
    assert manifest.handlers.key?("manual_review")
  end

  def test_all_handlers_are_handler_subclasses
    manifest.handlers.each_value do |klass|
      assert klass < Workflow::Handler, "#{klass} should be a subclass of Workflow::Handler"
    end
  end

  # --- prepare_context: amount derivation ---

  def test_prepare_context_derives_amount_from_amount_cents
    ctx = manifest.prepare_context(base_payload)
    assert_equal 350.0, ctx["amount"]
  end

  def test_prepare_context_does_not_mutate_original_payload
    payload = base_payload
    manifest.prepare_context(payload)
    refute payload.key?("amount")
    refute payload.key?("is_executive")
  end

  # --- prepare_context: is_executive derivation ---

  def test_ceo_is_executive
    ctx = manifest.prepare_context(base_payload(requester: "ceo@globex.com"))
    assert_equal true, ctx["is_executive"]
  end

  def test_cto_is_executive
    ctx = manifest.prepare_context(base_payload(requester: "cto@globex.com"))
    assert_equal true, ctx["is_executive"]
  end

  def test_regular_employee_is_not_executive
    ctx = manifest.prepare_context(base_payload(requester: "alice@globex.com"))
    assert_equal false, ctx["is_executive"]
  end

  def test_manager_is_not_executive
    ctx = manifest.prepare_context(base_payload(requester: "manager@globex.com"))
    assert_equal false, ctx["is_executive"]
  end
end
