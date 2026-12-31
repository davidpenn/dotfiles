use std/util "path add"

# macOS builds the system PATH (/etc/paths, /etc/paths.d) with path_helper from
# /etc/zprofile, which nu never reads. Do it here when nu is the login shell,
# otherwise /usr/local/bin and friends are missing.
if $nu.is-login and ("/usr/libexec/path_helper" | path exists) {
  let system_path = (^/usr/libexec/path_helper -s | parse --regex '(?m)^PATH="(?<path>[^"]*)"')
  if ($system_path | is-not-empty) {
    $env.PATH = ($system_path.0.path | split row (char esep))
  }
}

# Homebrew next, so the tools below resolve when nu is not started from zsh.
for dir in [/home/linuxbrew/.linuxbrew /opt/homebrew] {
  if ($dir | path exists) { path add ($dir | path join sbin) ($dir | path join bin) }
}

# Prompt: the same oh-my-posh theme as zsh. The init script is regenerated on
# every start into a vendor autoload dir, which nu sources after this file.
if (which oh-my-posh | is-not-empty) {
  let autoload = ($nu.data-dir | path join vendor autoload)
  mkdir $autoload
  (^oh-my-posh init nu --print --config ($nu.home-dir | path join .config ohmyposh zen.toml)
    | save --force ($autoload | path join oh-my-posh.nu))
}

# Path
let go_bin = ($env.GOPATH? | default ($nu.home-dir | path join go) | path join bin)
for dir in [
  $go_bin
  ($nu.home-dir | path join .local bin)
  ($nu.home-dir | path join .cargo bin)
  ($nu.home-dir | path join Library "Application Support" JetBrains Toolbox scripts)
] {
  if ($dir | path exists) { path add $dir }
}

# Machine-local variables as KEY=value lines, shared with zsh.
let extra = ($nu.home-dir | path join .extra.env)
if ($extra | path exists) {
  open $extra | load-env
}

$env.config.show_banner = false

# History: per host under ~/.cache, like zsh. Sqlite, so single entries can
# be deleted (see fzf-history below).
let history_dir = ($nu.home-dir | path join .cache (^hostname -s | str trim))
mkdir $history_dir
$env.config.history.file_format = "sqlite"
$env.config.history.path = ($history_dir | path join nu_history.sqlite3)

# Ctrl-R: fuzzy history search with fzf. Enter puts the entry on the command
# line, Ctrl-D deletes the entry and its duplicates from history.
def fzf-history [] {
  # fzf runs these with $SHELL, which may be nu, so force sh. They are passed
  # through the environment because fzf cannot parse SQL inside a --bind.
  let env_vars = {
    SHELL: /bin/sh
    HISTDB: $nu.history-path
    HISTLIST: "sqlite3 -readonly -separator '\t' \"$HISTDB\" \"select max(id), replace(command_line, char(10), ' ') from history group by command_line order by max(id) desc\""
    HISTDELETE: "sqlite3 \"$HISTDB\" \"delete from history where command_line = (select command_line from history where id = $1)\""
    FZF_DEFAULT_COMMAND: 'eval "$HISTLIST"'
  }
  let id = (with-env $env_vars {
    (^fzf --scheme history --delimiter '\t' --with-nth 2.. --accept-nth 1
      --query (commandline) --header "enter: use · ctrl-d: delete"
      --bind 'ctrl-d:execute-silent(sh -c "$HISTDELETE" sh {1})+reload(eval "$HISTLIST")')
  } | str trim)
  if ($id | is-empty) { return }
  (open $nu.history-path
    | query db "select command_line from history where id = ?" --params [($id | into int)]
    | get command_line.0
    | commandline edit --replace $in)
}

# Ctrl-G: jump to a directory commands were run in before, most recent first.
# The list comes from the working directory nu records with each history entry.
def --env fzf-cd-recent [] {
  let dir = (try {
    open $nu.history-path
    | query db "select cwd from history where cwd is not null group by cwd order by max(id) desc"
    | get cwd | where {|dir| $dir != $env.PWD and ($dir | path exists) } | str join "\n"
    | ^fzf --scheme path --header "recent directories" | str trim
  } catch { "" })
  if ($dir | is-not-empty) { cd $dir }
}

# Alt-C: jump to a directory below the current one.
def --env fzf-cd-below [] {
  let dir = (try {
    ^fd --type directory --hidden --exclude .git
    | ^fzf --scheme path --header $"directories below ($env.PWD)" | str trim
  } catch { "" })
  if ($dir | is-not-empty) { cd $dir }
}

if (which fzf | is-not-empty) {
  if (which sqlite3 | is-not-empty) {
    $env.config.keybindings ++= [{
      name: fzf_history
      modifier: control
      keycode: char_r
      mode: [emacs vi_insert vi_normal]
      event: { send: executehostcommand, cmd: "fzf-history" }
    }]
  }
  $env.config.keybindings ++= [{
    name: fzf_cd_recent
    modifier: control
    keycode: char_g
    mode: [emacs vi_insert vi_normal]
    event: { send: executehostcommand, cmd: "fzf-cd-recent" }
  }]
  if (which fd | is-not-empty) {
    $env.config.keybindings ++= [{
      name: fzf_cd_below
      modifier: alt
      keycode: char_c
      mode: [emacs vi_insert vi_normal]
      event: { send: executehostcommand, cmd: "fzf-cd-below" }
    }]
  }
}

# Review the commands that have never succeeded (typos, wrong flags) in fzf
# and delete the selected ones from history. Nothing is deleted unprompted.
def history-clean [] {
  let failed = (open $nu.history-path | query db "
    select max(id) as id, replace(command_line, char(10), ' ') as command
    from history group by command_line
    having sum(exit_status = 0 or exit_status is null) = 0
    order by max(id) desc")
  if ($failed | is-empty) { print "No failed commands in history."; return }
  let ids = ($failed | each {|row| $"($row.id)\t($row.command)" } | str join "\n"
    | (^fzf --multi --delimiter '\t' --with-nth 2.. --accept-nth 1
        --bind "ctrl-a:toggle-all"
        --header "tab: select · ctrl-a: all · enter: delete selected · esc: cancel")
    | lines | each { into int })
  if ($ids | is-empty) { return }
  let id_list = ($ids | str join ", ")
  (open $nu.history-path | query db $"delete from history where command_line in
    \(select command_line from history where id in \(($id_list)\)\)")
  print $"Deleted ($ids | length) commands from history."
}

# Aliases
alias gr = cd (^git rev-parse --show-toplevel | str trim)
alias k = kubectl
alias l = ls -a
alias ll = ls -al
alias pubip = dig +short myip.opendns.com @resolver1.opendns.com

# IPv4 addresses of this machine, loopback excluded.
def localip [] {
  sys net | get ip | flatten | where protocol == ipv4 and not loop | get address
}
