# inputrc-defaults

Readline key bindings for history search, kept in a single `.inputrc` file.
The defaults favour prefix search over plain reverse search: Up and Down walk
only the history entries that share the text already on the prompt.

## Motivation

Stock Readline maps the arrow keys to previous and next history. In long shell
sessions that means scrolling past unrelated commands. This repository pins a
small, auditable binding set and an installer that leaves an existing
configuration intact.

## Behaviour

- Up/Down and C-p/C-n run `history-search-backward` and
  `history-search-forward`.
- C-r keeps `reverse-search-history`; C-s maps to forward search and only
  helps when terminal flow control is off (`stty -ixon`).
- Word motion uses the emacs meta bindings plus the C-left/C-right escape
  sequences emitted by xterm-style terminals.
- `completion-ignore-case` and `show-all-if-ambiguous` are enabled; both
  affect completion rather than history.
- `enable-bracketed-paste` is ignored by Readline builds older than 7.0
  instead of failing the whole file.

## Edge cases

- An existing `~/.inputrc` is copied to `~/.inputrc.bak.<timestamp>` before
  the new file is linked.
- A symlink pointing outside the repository is refused unless `--force` is
  passed.
- `$include /etc/inputrc` stays first so distribution defaults still load.

## Usage

    git clone https://github.com/zknbb/inputrc-defaults.git
    cd inputrc-defaults
    ./install.sh --dry-run
    ./install.sh

## Tests

    ./tests/run.sh

The harness checks that every binding line parses, that no key sequence is
declared twice, and that the installer is idempotent under a temporary HOME.

## Known limitations

Readline versions are not probed at runtime; the file assumes 6.3 or newer.
Conflicts with a terminal emulator's own escape sequences are left to the
reader to override.
