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

  def payload(amount_cents)
    {
      "expense_id"   => "exp_test",
      "amount_cents" => amount_cents,
      "category"     => "travel",
      "submitted_by" => "tester@example.com"
    }
  end

  def run_silent(company_id, amount_cents)
    trace = nil
    capture_io { trace = engine(company_id).run(payload(amount_cents)) }
    T.must(trace)
  end

  # --- acme: auto-approves when amount > $100, else manual review ---

  def test_acme_high_amount_routes_to_auto_approve
    trace = run_silent("acme", 15_000) # $150
    assert trace.any? { |l| l.include?("auto_approve") }
    refute trace.any? { |l| l.include?("manual_review") }
  end

  def test_acme_low_amount_routes_to_manual_review
    trace = run_silent("acme", 5_000) # $50
    assert trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("auto_approve") }
  end

  def test_acme_exact_boundary_falls_to_else
    # $100.00 is not > 100.0, so routes to manual_review
    trace = run_silent("acme", 10_000)
    assert trace.any? { |l| l.include?("manual_review") }
  end

  def test_acme_trace_has_three_steps
    assert_equal 3, run_silent("acme", 15_000).length
  end

  # --- globex: rejects when amount > $500, else manual review ---

  def test_globex_large_amount_routes_to_notify_rejection
    trace = run_silent("globex", 60_000) # $600
    assert trace.any? { |l| l.include?("notify_rejection") }
    refute trace.any? { |l| l.include?("manual_review") }
  end

  def test_globex_moderate_amount_routes_to_manual_review
    trace = run_silent("globex", 15_000) # $150
    assert trace.any? { |l| l.include?("manual_review") }
    refute trace.any? { |l| l.include?("notify_rejection") }
  end

  def test_globex_trace_has_three_steps
    assert_equal 3, run_silent("globex", 60_000).length
  end

  # --- multi-tenant: same payload, different outcomes ---

  def test_acme_and_globex_diverge_on_same_payload
    # $150 — acme auto-approves it, globex sends it to manual review
    trace_acme   = run_silent("acme",   15_000)
    trace_globex = run_silent("globex", 15_000)

    assert trace_acme.any?   { |l| l.include?("auto_approve") }
    assert trace_globex.any? { |l| l.include?("manual_review") }
    refute trace_acme.any?   { |l| l.include?("manual_review") }
    refute trace_globex.any? { |l| l.include?("auto_approve") }
  end
end
