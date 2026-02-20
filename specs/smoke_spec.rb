# typed: true
# frozen_string_literal: true

require_relative "test_helper"
require "workflow/handler"
require "workflow/manifest"
require "workflow/engine"
require "workflow/validator"
require "workflow/printer"
require "workflow/graph/node"
require "workflow/graph/edge"
require "workflow/graph/repository"
require "workflow/ast/nodes/expression"
require "workflow/ast/operators/operator"
require "workflow/ast/operators/logical_operator"
require "workflow/ast/values/literal"
require "workflow/ast/values/variable"
require "workflow/ast/nodes/comparison"
require "workflow/ast/nodes/logical"
require "workflow/ast/evaluator"
require "expenses/manifest"
require "expenses/handlers/auto_approve"
require "expenses/handlers/manual_review"
require "expenses/handlers/notify_rejection"

class SmokeTest < Minitest::Test
  def test_workflow_modules_defined
    assert defined?(Workflow::Handler)
    assert defined?(Workflow::Manifest)
    assert defined?(Workflow::Engine)
    assert defined?(Workflow::Validator)
    assert defined?(Workflow::Printer)
  end

  def test_graph_classes_defined
    assert defined?(Workflow::Graph::Node)
    assert defined?(Workflow::Graph::Edge)
    assert defined?(Workflow::Graph::Repository)
    assert defined?(Workflow::Graph::Definition)
  end

  def test_ast_classes_defined
    assert defined?(Workflow::AST::Expression)
    assert defined?(Workflow::AST::Operator)
    assert defined?(Workflow::AST::LogicalOperator)
    assert defined?(Workflow::AST::Literal)
    assert defined?(Workflow::AST::Variable)
    assert defined?(Workflow::AST::Comparison)
    assert defined?(Workflow::AST::Logical)
    assert defined?(Workflow::AST::Evaluator)
  end

  def test_expenses_modules_defined
    assert defined?(Expenses::Manifest)
    assert defined?(Expenses::Handlers::AutoApprove)
    assert defined?(Expenses::Handlers::ManualReview)
    assert defined?(Expenses::Handlers::NotifyRejection)
  end

  # Value object construction

  def test_node_struct
    node = Workflow::Graph::Node.new(id: "n1", type: "trigger", data: {})
    assert_equal "n1", node.id
    assert_equal "trigger", node.type
    assert_equal({}, node.data)
  end

  def test_edge_struct
    edge = Workflow::Graph::Edge.new(from: "n1", to: "n2", label: "next")
    assert_equal "n1", edge.from
    assert_equal "n2", edge.to
    assert_equal "next", edge.label
  end

  def test_variable_struct
    var = Workflow::AST::Variable.new(name: "amount_cents")
    assert_equal "amount_cents", var.name
  end

  def test_variable_resolves_from_context
    var = Workflow::AST::Variable.new(name: "amount_cents")
    assert_equal 15000, var.resolve({ "amount_cents" => 15000 })
  end

  def test_literal_struct
    lit = Workflow::AST::Literal.new(value: "100", type: :number)
    assert_equal "100", lit.value
    assert_equal :number, lit.type
    assert_equal 100, lit.coerce
  end

  def test_operator_enum_values
    assert_equal "==", Workflow::AST::Operator::Eq.serialize
    assert_equal "!=", Workflow::AST::Operator::Neq.serialize
    assert_equal ">",  Workflow::AST::Operator::Gt.serialize
    assert_equal "<",  Workflow::AST::Operator::Lt.serialize
    assert_equal ">=", Workflow::AST::Operator::Gte.serialize
    assert_equal "<=", Workflow::AST::Operator::Lte.serialize
  end

  def test_operator_deserializes_from_string
    op = Workflow::AST::Operator.deserialize("==")
    assert_equal Workflow::AST::Operator::Eq, op
  end

  # Abstract class enforcement (Sorbet runtime)

  def test_manifest_is_abstract
    assert_raises(RuntimeError) { Workflow::Manifest.new }
  end

  def test_handler_is_abstract
    assert_raises(RuntimeError) { Workflow::Handler.new }
  end

  def test_expression_is_abstract
    assert_raises(RuntimeError) { Workflow::AST::Expression.new }
  end

  # Manifest variable definition struct

  def test_variable_definition_struct
    vd = Workflow::Manifest::VariableDefinition.new(name: "amount_cents", type: :number)
    assert_equal "amount_cents", vd.name
    assert_equal :number, vd.type
  end
end
