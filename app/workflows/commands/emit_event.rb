# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "json"
require_relative "../engine"
require_relative "../printer"
require_relative "../graph/repository"
require_relative "../../../config/registry"

module Workflow
  module Commands
    class EmitEvent
      extend T::Sig

      sig { params(event_path: String).void }
      def self.call(event_path:)
        payload    = T.cast(JSON.parse(File.read(event_path)), T::Hash[String, T.untyped])
        event_type = T.cast(payload["type"],       T.nilable(String))
        company_id = T.cast(payload["company_id"], T.nilable(String))

        raise ArgumentError, "event file must include a \"type\" field"       if event_type.nil?
        raise ArgumentError, "event file must include a \"company_id\" field" if company_id.nil?
        raise ArgumentError, "unknown event type #{event_type.inspect}. Known: #{Registry::EVENT_TYPES.keys.join(", ")}" unless Registry::EVENT_TYPES.key?(event_type)

        config         = Registry::EVENT_TYPES.fetch(event_type)
        manifest_class = T.cast(config[:manifest],      T.class_of(Workflow::Manifest))
        workflows_dir  = T.cast(config[:workflows_dir], String)

        graph   = Graph::Repository.new(workflows_dir).by_company_id(company_id)
        engine  = Engine.new(manifest: manifest_class.new, graph: graph)
        trace   = engine.run(payload)
        printer = Printer.new(graph: graph)

        puts "\nEvent:    #{event_type}  [company: #{company_id}]"
        puts "Workflow: #{manifest_class.name}"
        puts "#{"─" * 40}"
        printer.print_trace(trace)
      end
    end
  end
end
