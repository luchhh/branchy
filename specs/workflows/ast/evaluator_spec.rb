# typed: true
# frozen_string_literal: true

require_relative "../../test_helper"
require "app/workflows/ast/evaluator"
require "app/workflows/ast/nodes/expression"
require "app/workflows/ast/nodes/comparison"
require "app/workflows/ast/nodes/logical"
require "app/workflows/ast/values/variable"
require "app/workflows/ast/values/literal"
require "app/workflows/ast/operators/operator"
require "app/workflows/ast/operators/logical_operator"

class EvaluatorTest < Minitest::Test
  Expression = Workflow::AST::Expression
  Evaluator  = Workflow::AST::Evaluator

  # --- comparison: all six operators ---

  def test_eq_true
    assert eval_comparison("x", "==", 100, "x" => 100)
  end

  def test_eq_false
    refute eval_comparison("x", "==", 100, "x" => 99)
  end

  def test_neq_true
    assert eval_comparison("x", "!=", 100, "x" => 99)
  end

  def test_neq_false
    refute eval_comparison("x", "!=", 100, "x" => 100)
  end

  def test_gt_true
    assert eval_comparison("amount", ">", 10_000, "amount" => 15_000)
  end

  def test_gt_false_when_equal
    refute eval_comparison("amount", ">", 10_000, "amount" => 10_000)
  end

  def test_gt_false_when_less
    refute eval_comparison("amount", ">", 10_000, "amount" => 5_000)
  end

  def test_lt_true
    assert eval_comparison("amount", "<", 10_000, "amount" => 5_000)
  end

  def test_lt_false_when_equal
    refute eval_comparison("amount", "<", 10_000, "amount" => 10_000)
  end

  def test_gte_true_when_equal
    assert eval_comparison("amount", ">=", 10_000, "amount" => 10_000)
  end

  def test_gte_true_when_greater
    assert eval_comparison("amount", ">=", 10_000, "amount" => 10_001)
  end

  def test_gte_false_when_less
    refute eval_comparison("amount", ">=", 10_000, "amount" => 9_999)
  end

  def test_lte_true_when_equal
    assert eval_comparison("amount", "<=", 10_000, "amount" => 10_000)
  end

  def test_lte_false_when_greater
    refute eval_comparison("amount", "<=", 10_000, "amount" => 10_001)
  end

  # --- comparison: string and boolean ---

  def test_string_equality_match
    assert eval_comparison("category", "==", "travel", "category" => "travel")
  end

  def test_string_equality_no_match
    refute eval_comparison("category", "==", "travel", "category" => "food")
  end

  def test_boolean_equality
    assert eval_comparison("approved", "==", true, "approved" => true)
  end

  def test_boolean_inequality
    assert eval_comparison("approved", "!=", false, "approved" => true)
  end

  # --- logical AND ---

  def test_and_both_true
    assert eval_logical("AND", { "amount" => 15_000, "category" => "travel" })
  end

  def test_and_left_false
    refute eval_logical("AND", { "amount" => 1_000, "category" => "travel" })
  end

  def test_and_right_false
    refute eval_logical("AND", { "amount" => 15_000, "category" => "food" })
  end

  def test_and_both_false
    refute eval_logical("AND", { "amount" => 1_000, "category" => "food" })
  end

  # --- logical OR ---

  def test_or_both_true
    assert eval_logical("OR", { "amount" => 15_000, "category" => "travel" })
  end

  def test_or_left_true_right_false
    assert eval_logical("OR", { "amount" => 15_000, "category" => "food" })
  end

  def test_or_left_false_right_true
    assert eval_logical("OR", { "amount" => 1_000, "category" => "travel" })
  end

  def test_or_both_false
    refute eval_logical("OR", { "amount" => 1_000, "category" => "food" })
  end

  # --- nested logical ---

  def test_nested_logical_and_inside_or
    # (amount > 10000 AND category == "travel") OR amount > 50000
    expr = Expression.from_hash({
      "type" => "logical", "operator" => "OR",
      "left" => {
        "type" => "logical", "operator" => "AND",
        "left"  => { "type" => "comparison", "variable" => "amount", "operator" => ">",  "literal" => 10_000 },
        "right" => { "type" => "comparison", "variable" => "category", "operator" => "==", "literal" => "travel" }
      },
      "right" => { "type" => "comparison", "variable" => "amount", "operator" => ">", "literal" => 50_000 }
    })
    assert Evaluator.call(expr, { "amount" => 15_000, "category" => "travel" }) # left branch
    assert Evaluator.call(expr, { "amount" => 60_000, "category" => "food" })   # right branch
    refute Evaluator.call(expr, { "amount" => 5_000,  "category" => "food" })   # neither
  end

  # --- error cases ---

  def test_missing_variable_raises
    expr = Expression.from_hash({ "type" => "comparison", "variable" => "x", "operator" => "==", "literal" => 1 })
    assert_raises(KeyError) { Evaluator.call(expr, {}) }
  end

  def test_unknown_logical_operator_raises_on_deserialize
    # LogicalOperator is an enum — invalid values are rejected at deserialization time,
    # not at evaluation time. The enum makes the bad-operator case statically unreachable.
    assert_raises(KeyError) do
      Expression.from_hash({
        "type" => "logical", "operator" => "XOR",
        "left"  => { "type" => "comparison", "variable" => "x", "operator" => "==", "literal" => 1 },
        "right" => { "type" => "comparison", "variable" => "x", "operator" => "==", "literal" => 1 }
      })
    end
  end

  private

  def eval_comparison(variable, operator, literal, context)
    expr = Expression.from_hash({
      "type" => "comparison", "variable" => variable,
      "operator" => operator, "literal" => literal
    })
    Evaluator.call(expr, context)
  end

  # AND: amount > 10000, OR: category == "travel"
  def eval_logical(operator, context)
    expr = Expression.from_hash({
      "type" => "logical", "operator" => operator,
      "left"  => { "type" => "comparison", "variable" => "amount",   "operator" => ">",  "literal" => 10_000 },
      "right" => { "type" => "comparison", "variable" => "category", "operator" => "==", "literal" => "travel" }
    })
    Evaluator.call(expr, context)
  end
end
