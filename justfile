instructions := justfile_directory() / "global-instructions.md"

stow:
  mkdir -p $HOME/.config/opencode $HOME/.claude $HOME/.codex $HOME/.gemini/config
  ln -sf "{{instructions}}" $HOME/.claude/CLAUDE.md
  ln -sf "{{instructions}}" $HOME/.codex/AGENTS.md
  ln -sf "{{instructions}}" $HOME/.config/opencode/AGENTS.md
  ln -sf "{{instructions}}" $HOME/.gemini/config/AGENTS.md
  stow -t $HOME .

unstow:
  rm -rf $HOME/.claude/CLAUDE.md
  rm -rf $HOME/.codex/AGENTS.md
  rm -rf $HOME/.config/opencode/AGENTS.md
  rm -rf $HOME/.gemini/config/AGENTS.md
  stow -t $HOME -D .

defaults:
  ./.config/macos/defaults.sh
