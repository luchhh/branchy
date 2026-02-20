# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/workflows/engine"
require "app/workflows/graph/repository"
require "app/procurement/manifest"

class ProcurementEngineTest < Minitest::Test
  WORKFLOWS_DIR = File.expand_path("../../app/procurement/workflows", __dir__)

  def engine
    graph = Workflow::Graph::Repository.new(WORKFLOWS_DIR).by_company_id("globex")
    Workflow::Engine.new(manifest: Procurement::Manifest.new, graph: graph)
  end

  def payload(amount_cents:, requester: "alice@globex.com")
    {
      "purchase_id"  => "pur_test",
      "amount_cents" => amount_cents,
      "category"     => "equipment",
      "requester"    => requester
    }
  end

  def run_silent(amount_cents:, requester: "alice@globex.com")
    trace = nil
    capture_io { trace = engine.run(payload(amount_cents: amount_cents, requester: requester)) }
    T.must(trace)
  end

  # --- low amount: auto-approved immediately (≤ $200) ---

  def test_low_amount_auto_approves_without_document
    trace = run_silent(amount_cents: 5_000) # $50, non-executive
    assert trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("require_document") }
  end

  def test_low_amount_trace_has_three_steps
    assert_equal 3, run_silent(amount_cents: 5_000).length
  end

  # --- high amount + executive requester: require doc then auto-approve ---

  def test_high_amount_executive_requires_document_then_auto_approves
    trace = run_silent(amount_cents: 35_000, requester: "ceo@globex.com") # $350, executive
    assert trace.any? { |l| l.include?("require_document") }
    assert trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("manual_review") }
  end

  def test_high_amount_executive_trace_has_five_steps
    # trigger → check_amount → require_document → check_requester → auto_approve_exec
    assert_equal 5, run_silent(amount_cents: 35_000, requester: "ceo@globex.com").length
  end

  # --- high amount + non-executive requester: require doc then manual review ---

  def test_high_amount_non_executive_requires_document_then_manual_review
    trace = run_silent(amount_cents: 35_000, requester: "alice@globex.com") # $350, non-executive
    assert trace.any? { |l| l.include?("require_document") }
    assert trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("auto_approve") }
  end

  def test_high_amount_non_executive_trace_has_five_steps
    assert_equal 5, run_silent(amount_cents: 35_000, requester: "alice@globex.com").length
  end

  # --- exact boundary: $200.00 is not > 200.0, goes to else ---

  def test_exact_boundary_falls_to_auto_approve
    trace = run_silent(amount_cents: 20_000) # exactly $200
    assert trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("require_document") }
  end
end
