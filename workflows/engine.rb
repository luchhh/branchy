# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "manifest"
require_relative "validator"
require_relative "graph/blueprint"
require_relative "ast/nodes/expression"
require_relative "ast/evaluator"

module Workflow
  class Engine
    extend T::Sig

    sig { params(manifest: Manifest, graph: Graph::Blueprint).void }
    def initialize(manifest:, graph:)
      @manifest = T.let(manifest, Manifest)
      @graph    = T.let(graph,    Graph::Blueprint)
    end

    sig { params(event_payload: T::Hash[String, T.untyped]).returns(T::Array[String]) }
    def run(event_payload)
      nodes = @graph.nodes
      edges = @graph.edges
      entry = @graph.entry_node_id

      validator = Validator.new(nodes: nodes, edges: edges, manifest: @manifest, entry_node_id: entry)
      raise ArgumentError, "Invalid workflow: #{validator.errors.join("; ")}" unless validator.valid?

      context  = @manifest.prepare_context(event_payload)
      node_map = T.let(nodes.to_h { |n| [n.id, n] }, T::Hash[String, Graph::Node])

      traverse(entry, node_map, edges, context)
    end

    private

    sig do
      params(
        current_id: T.nilable(String),
        node_map:   T::Hash[String, Graph::Node],
        edges:      T::Array[Graph::Edge],
        context:    T::Hash[String, T.untyped]
      ).returns(T::Array[String])
    end
    def traverse(current_id, node_map, edges, context)
      return [] unless current_id

      node = node_map[current_id]
      return [] unless node

      next_id, trace_entry = step(node: node, edges: edges, context: context)
      [T.cast(trace_entry, String)] + traverse(next_id, node_map, edges, context)
    end

    sig do
      params(
        node:    Graph::Node,
        edges:   T::Array[Graph::Edge],
        context: T::Hash[String, T.untyped]
      ).returns([T.nilable(String), String])
    end
    def step(node:, edges:, context:)
      outgoing = edges.select { |e| e.from == node.id }

      case node.type
      when "trigger"
        [outgoing.find { |e| e.label == "next" }&.to,
         "[trigger] #{node.id}"]

      when "condition"
        cases   = T.cast(node.data["cases"], T::Array[T::Hash[String, T.untyped]])
        matched = cases.find do |c|
          expr = AST::Expression.from_hash(T.cast(c["expression"], T::Hash[String, T.untyped]))
          AST::Evaluator.call(expr, context)
        end

        if matched
          case_id = T.cast(matched["case_id"], String)
          [outgoing.find { |e| e.label == "case:#{case_id}" }&.to,
           "[condition] #{node.id} → case:#{case_id}"]
        else
          [outgoing.find { |e| e.label == "else" }&.to,
           "[condition] #{node.id} → else"]
        end

      when "action"
        handler_id    = T.cast(node.data["action_handler"], String)
        params        = T.cast(node.data.fetch("params", {}), T::Hash[String, T.untyped])
        handler_class = @manifest.handlers.fetch(handler_id)
        handler_class.new.call(context: context, params: params)
        [outgoing.find { |e| e.label == "next" }&.to,
         "[action] #{node.id} (#{handler_id})"]

      else
        raise ArgumentError, "Unknown node type: #{node.type.inspect}"
      end
    end
  end
end
