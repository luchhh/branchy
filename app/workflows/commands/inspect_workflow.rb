# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../printer"
require_relative "../graph/repository"
require_relative "../../../config/registry"

module Workflow
  module Commands
    class InspectWorkflow
      extend T::Sig

      sig { params(use_case: String, company_id: String).void }
      def self.call(use_case:, company_id:)
        raise ArgumentError, "unknown use case #{use_case.inspect}. Known: #{Registry::USE_CASES.keys.join(", ")}" unless Registry::USE_CASES.key?(use_case)

        config        = Registry::USE_CASES.fetch(use_case)
        workflows_dir = T.cast(config[:workflows_dir], String)

        graph   = Graph::Repository.new(workflows_dir).by_company_id(company_id)
        printer = Printer.new(graph: graph)

        puts "\nWorkflow: #{use_case}  [company: #{company_id}]"
        puts "#{"─" * 40}"
        printer.print_structure
      end
    end
  end
end
