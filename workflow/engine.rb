# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "manifest"
require_relative "validator"
require_relative "printer"
require_relative "graph/loader"
require_relative "ast/nodes/expression"
require_relative "ast/evaluator"

module Workflow
  class Engine
    extend T::Sig

    sig { params(manifest: Manifest, company_id: String, workflows_base_dir: String).void }
    def initialize(manifest:, company_id:, workflows_base_dir:)
      @manifest          = T.let(manifest,          Manifest)
      @company_id        = T.let(company_id,        String)
      @workflows_base_dir = T.let(workflows_base_dir, String)
    end

    # Runs the workflow for the given event payload.
    # Returns the execution trace as an array of step descriptions.
    sig { params(event_payload: T::Hash[String, T.untyped]).returns(T::Array[String]) }
    def run(event_payload)
      path   = File.join(@workflows_base_dir, "#{@company_id}.json")
      loader = Graph::Loader.new(path)
      nodes  = loader.nodes
      edges  = loader.edges
      entry  = loader.entry_node_id

      validator = Validator.new(nodes: nodes, edges: edges, manifest: @manifest, entry_node_id: entry)
      raise ArgumentError, "Invalid workflow: #{validator.errors.join("; ")}" unless validator.valid?

      context = @manifest.prepare_context(event_payload)

      node_map = T.let({}, T::Hash[String, Graph::Node])
      nodes.each { |n| node_map[n.id] = n }

      trace      = T.let([], T::Array[String])
      current_id = T.let(entry, T.nilable(String))

      while current_id
        node       = T.must(node_map[T.must(current_id)])
        current_id = step(node: node, edges: edges, context: context, trace: trace)
      end

      trace
    end

    private

    sig do
      params(
        node:    Graph::Node,
        edges:   T::Array[Graph::Edge],
        context: T::Hash[String, T.untyped],
        trace:   T::Array[String]
      ).returns(T.nilable(String))
    end
    def step(node:, edges:, context:, trace:)
      outgoing = edges.select { |e| e.from == node.id }

      case node.type
      when "trigger"
        trace << "[trigger] #{node.id}"
        outgoing.find { |e| e.label == "next" }&.to

      when "condition"
        cases   = T.cast(node.data["cases"], T::Array[T::Hash[String, T.untyped]])
        matched = cases.find do |c|
          expr = AST::Expression.from_hash(T.cast(c["expression"], T::Hash[String, T.untyped]))
          AST::Evaluator.call(expr, context)
        end

        if matched
          case_id = T.cast(matched["case_id"], String)
          trace << "[condition] #{node.id} → case:#{case_id}"
          outgoing.find { |e| e.label == "case:#{case_id}" }&.to
        else
          trace << "[condition] #{node.id} → else"
          outgoing.find { |e| e.label == "else" }&.to
        end

      when "action"
        handler_id    = T.cast(node.data["action_handler"], String)
        params        = T.cast(node.data.fetch("params", {}), T::Hash[String, T.untyped])
        handler_class = @manifest.handlers.fetch(handler_id)
        handler_class.new.call(context: context, params: params)
        trace << "[action] #{node.id} (#{handler_id})"
        outgoing.find { |e| e.label == "next" }&.to

      else
        raise ArgumentError, "Unknown node type: #{node.type.inspect}"
      end
    end
  end
end
