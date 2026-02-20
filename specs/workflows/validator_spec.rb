# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/workflows/validator"

class ValidatorTest < Minitest::Test
  Node     = Workflow::Graph::Node
  Edge     = Workflow::Graph::Edge
  Validator = Workflow::Validator

  # Minimal stub manifest with one registered handler
  class StubManifest < Workflow::Manifest
    def variables
      []
    end

    def handlers
      { "approve" => Workflow::Handler }
    end
  end

  def manifest
    StubManifest.new
  end

  # --- helpers ---

  def node(id, type, data = {})
    Node.new(id: id, type: type, data: data)
  end

  def edge(from, to, label)
    Edge.new(from: from, to: to, label: label)
  end

  def validator(nodes:, edges:, entry: "start")
    Validator.new(nodes: nodes, edges: edges, manifest: manifest, entry_node_id: entry)
  end

  # --- valid workflow ---

  def test_valid_simple_workflow
    nodes = [node("start", "trigger"), node("done", "action", { "action_handler" => "approve", "params" => {} })]
    edges = [edge("start", "done", "next")]
    v = validator(nodes: nodes, edges: edges)
    assert v.valid?
    assert_empty v.errors
  end

  def test_valid_workflow_with_condition
    nodes = [
      node("start",   "trigger"),
      node("check",   "condition", { "cases" => [{ "case_id" => "high", "expression" => {} }] }),
      node("approve", "action",    { "action_handler" => "approve", "params" => {} }),
      node("review",  "action",    { "action_handler" => "approve", "params" => {} })
    ]
    edges = [
      edge("start", "check",   "next"),
      edge("check", "approve", "case:high"),
      edge("check", "review",  "else")
    ]
    assert validator(nodes: nodes, edges: edges).valid?
  end

  # --- entry node ---

  def test_unknown_entry_node_id
    nodes = [node("start", "trigger")]
    v = validator(nodes: nodes, edges: [], entry: "missing")
    refute v.valid?
    assert_any_error_matches(v, "missing")
  end

  # --- edge endpoints ---

  def test_edge_from_unknown_node
    nodes = [node("start", "trigger")]
    edges = [edge("ghost", "start", "next")]
    v = validator(nodes: nodes, edges: edges)
    refute v.valid?
    assert_any_error_matches(v, "ghost")
  end

  def test_edge_to_unknown_node
    nodes = [node("start", "trigger")]
    edges = [edge("start", "nowhere", "next")]
    v = validator(nodes: nodes, edges: edges)
    refute v.valid?
    assert_any_error_matches(v, "nowhere")
  end

  # --- condition node completeness ---

  def test_condition_missing_else_edge
    nodes = [
      node("start", "trigger"),
      node("check", "condition", { "cases" => [{ "case_id" => "high", "expression" => {} }] }),
      node("end",   "action",    { "action_handler" => "approve", "params" => {} })
    ]
    edges = [edge("start", "check", "next"), edge("check", "end", "case:high")]
    v = validator(nodes: nodes, edges: edges)
    refute v.valid?
    assert_any_error_matches(v, "else")
  end

  def test_condition_missing_case_edge
    nodes = [
      node("start", "trigger"),
      node("check", "condition", { "cases" => [{ "case_id" => "high", "expression" => {} }] }),
      node("end",   "action",    { "action_handler" => "approve", "params" => {} })
    ]
    edges = [edge("start", "check", "next"), edge("check", "end", "else")]
    v = validator(nodes: nodes, edges: edges)
    refute v.valid?
    assert_any_error_matches(v, "case:high")
  end

  # --- action handler registration ---

  def test_unregistered_action_handler
    nodes = [
      node("start",  "trigger"),
      node("finish", "action", { "action_handler" => "unknown_handler", "params" => {} })
    ]
    edges = [edge("start", "finish", "next")]
    v = validator(nodes: nodes, edges: edges)
    refute v.valid?
    assert_any_error_matches(v, "unknown_handler")
  end

  private

  def assert_any_error_matches(validator, substring)
    assert validator.errors.any? { |e| e.include?(substring) },
      "Expected an error mentioning '#{substring}', got: #{validator.errors.inspect}"
  end
end
