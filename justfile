stow:
  mkdir -p $HOME/.config/
  stow -t $HOME .

unstow:
  stow -t $HOME -D .

defaults:
  ./.config/macos/defaults.sh
