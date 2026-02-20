# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/workflows/engine"
require "app/workflows/graph/repository"

class EngineTest < Minitest::Test
  require "tmpdir"
  require "json"

  # -- Stub handlers that record calls ----------------------------------------

  CALLS = T.let([], T::Array[String])

  class TrackingHandler < Workflow::Handler
    sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
    def call(context:, params:)
      CALLS << self.class.name
    end
  end

  class AutoApproveHandler < TrackingHandler; end
  class ManualReviewHandler < TrackingHandler; end

  # -- Stub manifest -----------------------------------------------------------

  class StubManifest < Workflow::Manifest
    sig { override.returns(T::Array[Workflow::Manifest::VariableDefinition]) }
    def variables
      []
    end

    sig { override.returns(T::Hash[String, T.class_of(Workflow::Handler)]) }
    def handlers
      { "auto_approve" => AutoApproveHandler, "manual_review" => ManualReviewHandler }
    end

    sig { override.params(event_payload: T::Hash[String, T.untyped]).returns(T::Hash[String, T.untyped]) }
    def prepare_context(event_payload)
      event_payload
    end
  end

  # -- Fixture workflow --------------------------------------------------------
  #
  #  start (trigger)
  #    → check (condition: amount > 10000)
  #        case:high → auto_approve (action)
  #        else      → manual_review (action)

  WORKFLOW = {
    "entry_node_id" => "start",
    "nodes" => [
      { "id" => "start",         "type" => "trigger",   "data" => {} },
      { "id" => "check",         "type" => "condition",
        "data" => { "cases" => [{ "case_id" => "high",
                                  "expression" => { "type" => "comparison",
                                                    "variable" => "amount",
                                                    "operator" => ">",
                                                    "literal"  => 10_000 } }] } },
      { "id" => "auto_approve",  "type" => "action",
        "data" => { "action_handler" => "auto_approve", "params" => {} } },
      { "id" => "manual_review", "type" => "action",
        "data" => { "action_handler" => "manual_review", "params" => {} } }
    ],
    "edges" => [
      { "from" => "start", "to" => "check",         "label" => "next" },
      { "from" => "check", "to" => "auto_approve",  "label" => "case:high" },
      { "from" => "check", "to" => "manual_review", "label" => "else" }
    ]
  }.freeze

  # -- Setup -------------------------------------------------------------------

  def setup
    CALLS.clear
    @dir = Dir.mktmpdir
    File.write(File.join(@dir, "acme.json"), JSON.dump(WORKFLOW))
    graph   = Workflow::Graph::Repository.new(@dir).by_company_id("acme")
    @engine = Workflow::Engine.new(manifest: StubManifest.new, graph: graph)
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  # -- Routing -----------------------------------------------------------------

  def test_high_amount_routes_to_auto_approve
    @engine.run({ "amount" => 15_000 })
    assert_includes CALLS, "EngineTest::AutoApproveHandler"
    refute_includes CALLS, "EngineTest::ManualReviewHandler"
  end

  def test_low_amount_routes_to_manual_review
    @engine.run({ "amount" => 5_000 })
    assert_includes CALLS, "EngineTest::ManualReviewHandler"
    refute_includes CALLS, "EngineTest::AutoApproveHandler"
  end

  def test_exact_boundary_falls_to_else
    @engine.run({ "amount" => 10_000 }) # > 10000 is false when equal
    assert_includes CALLS, "EngineTest::ManualReviewHandler"
  end

  # -- Trace content -----------------------------------------------------------

  def test_trace_includes_trigger_step
    trace = @engine.run({ "amount" => 15_000 })
    assert trace.any? { |l| l.include?("[trigger]") && l.include?("start") }
  end

  def test_trace_includes_condition_case_step
    trace = @engine.run({ "amount" => 15_000 })
    assert trace.any? { |l| l.include?("[condition]") && l.include?("case:high") }
  end

  def test_trace_includes_condition_else_step
    trace = @engine.run({ "amount" => 5_000 })
    assert trace.any? { |l| l.include?("[condition]") && l.include?("else") }
  end

  def test_trace_includes_action_step
    trace = @engine.run({ "amount" => 15_000 })
    assert trace.any? { |l| l.include?("[action]") && l.include?("auto_approve") }
  end

  def test_trace_has_three_steps
    assert_equal 3, @engine.run({ "amount" => 15_000 }).length
  end

  # -- Validation --------------------------------------------------------------

  def test_invalid_workflow_raises
    File.write(File.join(@dir, "acme.json"), JSON.dump(WORKFLOW.merge("entry_node_id" => "nonexistent")))
    graph  = Workflow::Graph::Repository.new(@dir).by_company_id("acme")
    engine = Workflow::Engine.new(manifest: StubManifest.new, graph: graph)
    assert_raises(ArgumentError) { engine.run({ "amount" => 1 }) }
  end
end
