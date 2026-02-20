# typed: true
# frozen_string_literal: true

require_relative "../../test_helper"
require "app/workflows/ast/nodes/expression"
require "app/workflows/ast/nodes/comparison"
require "app/workflows/ast/nodes/logical"

class ExpressionTest < Minitest::Test
  Expression     = Workflow::AST::Expression
  Comparison     = Workflow::AST::Comparison
  Logical        = Workflow::AST::Logical
  Operator       = Workflow::AST::Operator
  LogicalOperator = Workflow::AST::LogicalOperator

  # --- from_hash: comparison ---

  def test_from_hash_returns_comparison
    assert_instance_of Comparison, Expression.from_hash(comparison_data("amount_cents", ">", 10_000))
  end

  def test_from_hash_comparison_sets_variable
    expr = Expression.from_hash(comparison_data("amount_cents", ">", 10_000))
    assert_equal "amount_cents", expr.variable.name
  end

  def test_from_hash_comparison_sets_operator
    expr = Expression.from_hash(comparison_data("amount_cents", ">", 10_000))
    assert_equal Operator::Gt, expr.operator
  end

  def test_from_hash_comparison_sets_literal_value
    expr = Expression.from_hash(comparison_data("amount_cents", ">", 10_000))
    assert_equal "10000", expr.literal.value
  end

  # --- literal type inference ---

  def test_infers_number_type_for_integer
    assert_equal :number, Expression.from_hash(comparison_data("x", "==", 42)).literal.type
  end

  def test_infers_number_type_for_float
    assert_equal :number, Expression.from_hash(comparison_data("x", "==", 3.14)).literal.type
  end

  def test_infers_string_type
    assert_equal :string, Expression.from_hash(comparison_data("category", "==", "travel")).literal.type
  end

  def test_infers_boolean_type_for_true
    assert_equal :boolean, Expression.from_hash(comparison_data("approved", "==", true)).literal.type
  end

  def test_infers_boolean_type_for_false
    assert_equal :boolean, Expression.from_hash(comparison_data("approved", "==", false)).literal.type
  end

  # --- from_hash: logical ---

  def test_from_hash_returns_logical
    assert_instance_of Logical, Expression.from_hash(logical_data("AND"))
  end

  def test_from_hash_logical_sets_operator
    assert_equal LogicalOperator::And, Expression.from_hash(logical_data("AND")).operator
  end

  def test_from_hash_logical_children_are_comparisons
    expr = Expression.from_hash(logical_data("OR"))
    assert_instance_of Comparison, expr.left
    assert_instance_of Comparison, expr.right
  end

  # --- nested logical (recursive) ---

  def test_from_hash_nested_logical
    data = {
      "type" => "logical", "operator" => "AND",
      "left"  => logical_data("OR"),
      "right" => comparison_data("category", "==", "travel")
    }
    expr = Expression.from_hash(data)
    assert_instance_of Logical,     expr
    assert_instance_of Logical,     expr.left
    assert_instance_of Comparison,  expr.right
  end

  # --- unknown type raises ---

  def test_from_hash_raises_for_unknown_type
    err = assert_raises(ArgumentError) { Expression.from_hash({ "type" => "unknown_node" }) }
    assert_match "unknown_node", err.message
  end

  def test_from_hash_raises_for_nil_type
    assert_raises(ArgumentError) { Expression.from_hash({ "type" => nil }) }
  end

  private

  def comparison_data(variable, operator, literal)
    { "type" => "comparison", "variable" => variable, "operator" => operator, "literal" => literal }
  end

  def logical_data(operator)
    {
      "type" => "logical", "operator" => operator,
      "left"  => comparison_data("amount_cents", ">", 5_000),
      "right" => comparison_data("amount_cents", "<", 50_000)
    }
  end
end
