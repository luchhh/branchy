# typed: true
# frozen_string_literal: true

require_relative "../test_helper"
require "app/workflows/printer"

class PrinterTest < Minitest::Test
  Node       = Workflow::Graph::Node
  Edge       = Workflow::Graph::Edge
  Blueprint  = Workflow::Graph::Blueprint
  Printer    = Workflow::Printer

  def graph
    Blueprint.new(
      nodes: [
        Node.new(id: "start",         type: "trigger",   data: {}),
        Node.new(id: "check",         type: "condition", data: {
          "cases" => [{
            "case_id"    => "high",
            "expression" => { "type" => "comparison", "variable" => "amount",
                              "operator" => ">", "literal" => 100.0 }
          }]
        }),
        Node.new(id: "auto_approve",  type: "action", data: { "action_handler" => "auto_approve",  "params" => {} }),
        Node.new(id: "manual_review", type: "action", data: { "action_handler" => "manual_review", "params" => {} })
      ],
      edges: [
        Edge.new(from: "start", to: "check",         label: "next"),
        Edge.new(from: "check", to: "auto_approve",  label: "case:high"),
        Edge.new(from: "check", to: "manual_review", label: "else")
      ],
      entry_node_id: "start"
    )
  end

  def printer
    Printer.new(graph: graph)
  end

  # --- print_structure: node labels ---

  def test_print_structure_includes_trigger_node
    assert_output(/\[trigger\].*start/) { printer.print_structure }
  end

  def test_print_structure_includes_condition_node
    assert_output(/\[condition\].*check/) { printer.print_structure }
  end

  def test_print_structure_includes_action_nodes
    out = capture_io { printer.print_structure }.first
    assert_match "auto_approve",  out
    assert_match "manual_review", out
  end

  # --- print_structure: graph connectors ---

  def test_print_structure_shows_downward_arrows
    assert_output(/▼/) { printer.print_structure }
  end

  def test_print_structure_shows_branch_connectors
    out = capture_io { printer.print_structure }.first
    assert_match "├──", out
    assert_match "└──", out
  end

  def test_print_structure_shows_edge_labels
    out = capture_io { printer.print_structure }.first
    assert_match "next",      out
    assert_match "case:high", out
    assert_match "else",      out
  end

  # --- print_structure: expression rendering ---

  def test_print_structure_renders_comparison_expression
    assert_output(/amount > 100\.0/) { printer.print_structure }
  end

  def test_print_structure_renders_logical_expression
    entry  = Node.new(id: "start",  type: "trigger",   data: {})
    gate   = Node.new(id: "gate",   type: "condition", data: {
      "cases" => [{
        "case_id"    => "both",
        "expression" => {
          "type"     => "logical",
          "operator" => "AND",
          "left"     => { "type" => "comparison", "variable" => "x", "operator" => ">", "literal" => 1 },
          "right"    => { "type" => "comparison", "variable" => "y", "operator" => "<", "literal" => 10 }
        }
      }]
    })
    act    = Node.new(id: "act",    type: "action",    data: { "action_handler" => "do_it", "params" => {} })
    fallbk = Node.new(id: "fallbk", type: "action",    data: { "action_handler" => "skip",  "params" => {} })
    es = [
      Edge.new(from: "start", to: "gate",   label: "next"),
      Edge.new(from: "gate",  to: "act",    label: "case:both"),
      Edge.new(from: "gate",  to: "fallbk", label: "else")
    ]
    g = Blueprint.new(nodes: [entry, gate, act, fallbk], edges: es, entry_node_id: "start")
    p = Printer.new(graph: g)
    assert_output(/x > 1 AND y < 10/) { p.print_structure }
  end

  def test_print_structure_no_trigger_node_prints_message
    p = Printer.new(graph: Blueprint.new(nodes: [], edges: [], entry_node_id: ""))
    assert_output(/no trigger/) { p.print_structure }
  end

  # --- print_trace ---

  def test_print_trace_outputs_each_step
    trace = ["[trigger] start", "[condition] check → case:high", "[action] auto_approve (auto_approve)"]
    out   = capture_io { printer.print_trace(trace) }.first
    assert_match "[trigger] start",   out
    assert_match "[condition] check", out
    assert_match "[action] auto_approve", out
  end

  def test_print_trace_outputs_header_and_footer
    out = capture_io { printer.print_trace([]) }.first
    assert_match "Execution trace", out
    assert_match "Done",            out
  end
end
