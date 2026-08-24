# frozen_string_literal: true

# Loaded by Bridgetown's PluginManager at CLI boot (via the `bridgetown_features`
# gemspec metadata). Registration is deferred so the command file is only required
# once `bridgetown-core/commands/application` is on the stack.
Bridgetown::Commands::Registrations.register do
  require "bridgetown/causeway"

  register Bridgetown::Causeway::Command, :causeway
end
