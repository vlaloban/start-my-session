#!/bin/zsh -f
set -eu
path=("$HOME/.local/bin" /opt/homebrew/bin /usr/local/bin "$HOME"/.nvm/versions/node/v*/bin(N/nOm) /usr/bin /bin /usr/sbin /sbin)
export PATH LANG=en_US.UTF-8
cd /private/tmp
case "$1" in
  anthropic)
    (( $+commands[claude] )) || exit 80
    export CLAUDE_CODE_SAFE_MODE=1
    if [[ $2 = login ]]; then exec claude auth login --claudeai; fi
    info=$(claude auth status) || exit 81
    field() { print -r -- "$info" | /usr/bin/plutil -extract "$1" raw -o - -; }
    [[ $(field authMethod) = claude.ai && $(field apiProvider) = firstParty ]] || exit 81
    case "$(field subscriptionType)" in max|pro|team|enterprise|ultra) ;; *) exit 81;; esac
    [[ $2 = send ]] || exit 0
    case "$3" in haiku|sonnet) ;; *) exit 82;; esac
    exec claude -p --safe-mode --setting-sources '' --strict-mcp-config --tools '' --no-session-persistence --model "$3" --system-prompt 'Reply with only the word Hello' 'Hello' </dev/null
    ;;
  openai)
    (( $+commands[codex] )) || exit 80
    if [[ $2 = login ]]; then exec codex login; fi
    info=$(codex login status 2>&1) || exit 81
    [[ "$info" = 'Logged in using ChatGPT' ]] || exit 81
    [[ $2 = send ]] || exit 0
    case "$3" in gpt-6-luna|gpt-6.1-terra) ;; *) exit 82;; esac
    exec codex exec --ignore-user-config --ephemeral --skip-git-repo-check --sandbox read-only -c 'forced_login_method="chatgpt"' -c 'model_reasoning_effort="low"' -c 'project_doc_max_bytes=0' -m "$3" 'Hello. Reply with only the word Hello.' </dev/null
    ;;
  *) exit 82;;
esac
