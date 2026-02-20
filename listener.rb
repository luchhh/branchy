# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "json"
require_relative "workflow/engine"
require_relative "workflow/graph/loader"
require_relative "workflow/printer"
require_relative "expenses/manifest"
require_relative "procurement/manifest"

module Listener
  extend T::Sig

  # Maps event type → use case configuration
  EVENT_TYPE_REGISTRY = T.let(
    {
      "expense_submitted"  => { manifest: Expenses::Manifest,    workflows_dir: File.expand_path("expenses/workflows",    __dir__) },
      "purchase_requested" => { manifest: Procurement::Manifest, workflows_dir: File.expand_path("procurement/workflows", __dir__) }
    }.freeze,
    T::Hash[String, T::Hash[Symbol, T.untyped]]
  )

  # Maps use case name → use case configuration (for inspect)
  USE_CASE_REGISTRY = T.let(
    {
      "expense_approval"  => { manifest: Expenses::Manifest,    workflows_dir: File.expand_path("expenses/workflows",    __dir__) },
      "purchase_approval" => { manifest: Procurement::Manifest, workflows_dir: File.expand_path("procurement/workflows", __dir__) }
    }.freeze,
    T::Hash[String, T::Hash[Symbol, T.untyped]]
  )

  sig { params(args: T::Array[String]).void }
  def self.start(args)
    command = args[0]

    case command
    when "emit"
      event_path = args[1]
      if event_path.nil?
        puts "Error: missing event file argument"
        exit 1
      end
      unless File.exist?(event_path)
        puts "Error: event file not found: #{event_path}"
        exit 1
      end
      run_emit(event_path: event_path)

    when "inspect"
      use_case   = extract_option(args, "--use-case")
      company_id = extract_option(args, "--company")

      if use_case.nil?
        puts "Error: missing --use-case. Known: #{USE_CASE_REGISTRY.keys.join(", ")}"
        exit 1
      end
      if company_id.nil?
        puts "Error: missing --company <id>"
        exit 1
      end
      unless USE_CASE_REGISTRY.key?(use_case)
        puts "Error: unknown use case #{use_case.inspect}. Known: #{USE_CASE_REGISTRY.keys.join(", ")}"
        exit 1
      end
      run_inspect(use_case: use_case, company_id: company_id)

    else
      puts "Usage: listener.rb <command> [options]"
      puts "  emit    <event.json>"
      puts "  inspect --use-case <use_case> --company <id>"
      puts ""
      puts "  event types : #{EVENT_TYPE_REGISTRY.keys.join(", ")}"
      puts "  use cases   : #{USE_CASE_REGISTRY.keys.join(", ")}"
      exit 1
    end
  end

  sig { params(event_path: String).void }
  def self.run_emit(event_path:)
    payload    = T.cast(JSON.parse(File.read(event_path)), T::Hash[String, T.untyped])
    event_type = T.cast(payload["type"], T.nilable(String))
    company_id = T.cast(payload["company_id"], T.nilable(String))

    if event_type.nil?
      puts "Error: event file must include a \"type\" field"
      exit 1
    end
    if company_id.nil?
      puts "Error: event file must include a \"company_id\" field"
      exit 1
    end
    unless EVENT_TYPE_REGISTRY.key?(event_type)
      puts "Error: unknown event type #{event_type.inspect}. Known: #{EVENT_TYPE_REGISTRY.keys.join(", ")}"
      exit 1
    end

    config         = EVENT_TYPE_REGISTRY.fetch(event_type)
    manifest_class = T.cast(config[:manifest],      T.class_of(Workflow::Manifest))
    workflows_dir  = T.cast(config[:workflows_dir], String)

    engine  = Workflow::Engine.new(
      manifest:           manifest_class.new,
      company_id:         company_id,
      workflows_base_dir: workflows_dir
    )
    trace   = engine.run(payload)
    loader  = Workflow::Graph::Loader.new(File.join(workflows_dir, "#{company_id}.json"))
    printer = Workflow::Printer.new(nodes: loader.nodes, edges: loader.edges)
    puts "\nEvent:    #{event_type}  [company: #{company_id}]"
    puts "Workflow: #{manifest_class.name}"
    puts "#{"─" * 40}"
    printer.print_trace(trace)
  end

  sig { params(use_case: String, company_id: String).void }
  def self.run_inspect(use_case:, company_id:)
    config        = USE_CASE_REGISTRY.fetch(use_case)
    workflows_dir = T.cast(config[:workflows_dir], String)

    loader  = Workflow::Graph::Loader.new(File.join(workflows_dir, "#{company_id}.json"))
    printer = Workflow::Printer.new(nodes: loader.nodes, edges: loader.edges)
    puts "\nWorkflow: #{use_case}  [company: #{company_id}]"
    puts "#{"─" * 40}"
    printer.print_structure
  end

  sig { params(args: T::Array[String], flag: String).returns(T.nilable(String)) }
  def self.extract_option(args, flag)
    idx = args.index(flag)
    idx ? args[idx + 1] : nil
  end

  private_class_method :run_emit, :run_inspect, :extract_option
end

Listener.start(ARGV) if __FILE__ == $PROGRAM_NAME
