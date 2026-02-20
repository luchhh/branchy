# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/workflows/engine"
require "app/workflows/graph/repository"
require "app/expenses/manifest"

class ExpensesEngineTest < Minitest::Test
  WORKFLOWS_DIR = File.expand_path("../../app/expenses/workflows", __dir__)

  def engine(company_id)
    graph = Workflow::Graph::Repository.new(WORKFLOWS_DIR).by_company_id(company_id)
    Workflow::Engine.new(manifest: Expenses::Manifest.new, graph: graph)
  end

  def payload(amount_cents, category: "travel")
    {
      "expense_id"   => "exp_test",
      "amount_cents" => amount_cents,
      "category"     => category,
      "submitted_by" => "tester@example.com"
    }
  end

  def run_silent(company_id, amount_cents, category: "travel")
    trace = nil
    capture_io { trace = engine(company_id).run(payload(amount_cents, category: category)) }
    T.must(trace)
  end

  # --- acme: < $50 → auto_approve, < $200 → manual_review, else → notify_rejection ---

  def test_acme_low_amount_auto_approves
    trace = run_silent("acme", 3_000) # $30 — below $50
    assert trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("notify_rejection") }
  end

  def test_acme_medium_amount_routes_to_manual_review
    trace = run_silent("acme", 10_000) # $100 — between $50 and $200
    assert trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("notify_rejection") }
  end

  def test_acme_large_amount_routes_to_notify_rejection
    trace = run_silent("acme", 30_000) # $300 — above $200
    assert trace.any? { |l| l.include?("notify_rejection") }
    refute trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("manual_review") }
  end

  def test_acme_exact_low_boundary_falls_to_medium
    trace = run_silent("acme", 5_000) # exactly $50 — not < 50, so case:medium
    assert trace.any? { |l| l.include?("manual_review") }
  end

  def test_acme_trace_has_three_steps
    assert_equal 3, run_silent("acme", 3_000).length
  end

  # --- globex: rejects when amount > $500 AND category == travel, else manual review ---

  def test_globex_large_travel_routes_to_notify_rejection
    trace = run_silent("globex", 60_000, category: "travel") # $600, travel — both conditions true
    assert trace.any? { |l| l.include?("notify_rejection") }
    refute trace.any? { |l| l.include?("manual_review") }
  end

  def test_globex_large_non_travel_falls_to_manual_review
    trace = run_silent("globex", 60_000, category: "equipment") # $600, not travel — AND is false
    assert trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("notify_rejection") }
  end

  def test_globex_moderate_amount_falls_to_manual_review
    trace = run_silent("globex", 15_000) # $150, travel — amount condition false
    assert trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("notify_rejection") }
  end

  def test_globex_trace_has_three_steps
    assert_equal 3, run_silent("globex", 60_000).length
  end

  # --- multi-tenant: same payload, different outcomes ---

  def test_acme_and_globex_diverge_on_same_payload
    # $30 + travel — acme auto-approves (< $50), globex sends to manual review (not > $500)
    trace_acme   = run_silent("acme",   3_000, category: "travel")
    trace_globex = run_silent("globex", 3_000, category: "travel")

    assert trace_acme.any?   { |l| l.include?("auto_approve") }
    assert trace_globex.any? { |l| l.include?("manual_review") }
    refute trace_acme.any?   { |l| l.include?("manual_review") }
    refute trace_globex.any? { |l| l.include?("auto_approve") }
  end
end
