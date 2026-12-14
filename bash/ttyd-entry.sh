#!/usr/bin/env bash

# Sanitize the ?arg= value passed by ttyd
tn="${1//[^a-zA-Z0-9_-]/}"

# Start an interactive bash shell using a temporary init script
# so ~/.bash_profile stays completely untouched
exec bash --init-file <(cat << 'EOF'
[ -f ~/.bash_profile ] && source ~/.bash_profile
[ -f ~/.bashrc ] && source ~/.bashrc

# Mandatory to change to the cases directory
cd "$HOME/cases" || exit 1

# If a ticket number was passed as an argument, call AgentsMD with it
if [[ -n "$tn" ]]; then
  AgentsMD "" "$tn"
fi
EOF
) -i
