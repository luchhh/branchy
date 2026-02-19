# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "set"
require_relative "graph/node"
require_relative "graph/edge"

module Workflow
  class Printer
    extend T::Sig

    sig { params(nodes: T::Array[Graph::Node], edges: T::Array[Graph::Edge]).void }
    def initialize(nodes:, edges:)
      @nodes = T.let(nodes, T::Array[Graph::Node])
      @edges = T.let(edges, T::Array[Graph::Edge])
    end

    sig { void }
    def print_structure
      entry = @nodes.find { |n| n.type == "trigger" }
      unless entry
        puts "(no trigger node found)"
        return
      end

      node_map = T.let({}, T::Hash[String, Graph::Node])
      @nodes.each { |n| node_map[n.id] = n }

      edge_map = T.let({}, T::Hash[String, T::Array[Graph::Edge]])
      @edges.each do |e|
        (edge_map[e.from] ||= []) << e
      end

      visited = T.let(Set.new, T::Set[String])
      render_node(T.must(entry).id, node_map, edge_map, visited, "")
    end

    sig { params(trace: T::Array[String]).void }
    def print_trace(trace)
      puts "\n--- Execution trace ---"
      trace.each { |line| puts "  #{line}" }
      puts "--- Done ---\n"
    end

    private

    sig do
      params(
        node_id:  String,
        node_map: T::Hash[String, Graph::Node],
        edge_map: T::Hash[String, T::Array[Graph::Edge]],
        visited:  T::Set[String],
        indent:   String
      ).void
    end
    def render_node(node_id, node_map, edge_map, visited, indent)
      return if visited.include?(node_id)
      visited.add(node_id)

      node = node_map[node_id]
      return unless node

      puts "#{indent}#{node_badge(node)}"

      outgoing = edge_map[node_id] || []
      return if outgoing.empty?

      if outgoing.length == 1
        edge = T.must(outgoing.first)
        puts "#{indent}    │ #{edge.label}"
        puts "#{indent}    ▼"
        render_node(edge.to, node_map, edge_map, visited, indent)
      else
        puts "#{indent}    │"
        outgoing.each_with_index do |edge, i|
          is_last      = i == outgoing.length - 1
          connector    = is_last ? "└──" : "├──"
          child_cont   = is_last ? "    " : "│   "
          child_indent = "#{indent}    #{child_cont}"

          expr_text = case_expression_text(node, edge.label)
          suffix    = expr_text ? "  (#{expr_text})" : ""

          puts "#{indent}    #{connector} #{edge.label}#{suffix}"
          puts "#{child_indent}│"
          puts "#{child_indent}▼"
          render_node(edge.to, node_map, edge_map, visited, child_indent)
          puts "#{indent}    │" unless is_last
        end
      end
    end

    sig { params(node: Graph::Node).returns(String) }
    def node_badge(node)
      case node.type
      when "trigger"
        "[trigger]   #{node.id}"
      when "condition"
        "[condition] #{node.id}"
      when "action"
        handler = node.data["action_handler"] || "?"
        "[action]    #{node.id}  (#{handler})"
      else
        "[#{node.type}] #{node.id}"
      end
    end

    sig { params(node: Graph::Node, edge_label: String).returns(T.nilable(String)) }
    def case_expression_text(node, edge_label)
      return nil unless node.type == "condition"
      return nil unless edge_label.start_with?("case:")

      case_id = edge_label.sub("case:", "")
      cases   = T.cast(node.data["cases"], T.nilable(T::Array[T.untyped])) || []
      matched = cases.find { |c| c["case_id"] == case_id }
      return nil unless matched

      expr_hash = T.cast(T.must(matched)["expression"], T.nilable(T::Hash[String, T.untyped]))
      expr_hash ? render_expression(expr_hash) : nil
    end

    sig { params(expr: T::Hash[String, T.untyped]).returns(String) }
    def render_expression(expr)
      case expr["type"]
      when "comparison"
        "#{expr["variable"]} #{expr["operator"]} #{expr["literal"]}"
      when "logical"
        left  = render_expression(T.cast(expr["left"],  T::Hash[String, T.untyped]))
        right = render_expression(T.cast(expr["right"], T::Hash[String, T.untyped]))
        "(#{left} #{expr["operator"]} #{right})"
      else
        expr.inspect
      end
    end
  end
end
