# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "workflow/commands/emit_event"
require_relative "workflow/commands/inspect_workflow"
require_relative "config/registry"

module Listener
  extend T::Sig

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
      Workflow::Commands::EmitEvent.call(event_path: event_path)

    when "inspect"
      use_case   = extract_option(args, "--use-case")
      company_id = extract_option(args, "--company")

      if use_case.nil?
        puts "Error: missing --use-case. Known: #{Registry::USE_CASES.keys.join(", ")}"
        exit 1
      end
      if company_id.nil?
        puts "Error: missing --company <id>"
        exit 1
      end
      Workflow::Commands::InspectWorkflow.call(use_case: use_case, company_id: company_id)

    else
      puts "Usage: listener.rb <command> [options]"
      puts "  emit    <event.json>"
      puts "  inspect --use-case <use_case> --company <id>"
      puts ""
      puts "  event types : #{Registry::EVENT_TYPES.keys.join(", ")}"
      puts "  use cases   : #{Registry::USE_CASES.keys.join(", ")}"
      exit 1
    end
  end

  sig { params(args: T::Array[String], flag: String).returns(T.nilable(String)) }
  def self.extract_option(args, flag)
    idx = args.index(flag)
    idx ? args[idx + 1] : nil
  end

  private_class_method :extract_option
end

Listener.start(ARGV) if __FILE__ == $PROGRAM_NAME
