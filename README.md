# noob-nvim

A Neovim config for reading and changing code, with AI that runs on your own computer. Code suggestions, chat and a searchable collection of your own fixes all use a local model through [Ollama](https://ollama.com). The AI part is optional: without Ollama, the rest works as a normal editor.

![Dashboard image](dashboard.png)

## What you need

Used and tested on Linux with Neovim 0.12.7.

| Needed | For |
|---|---|
| Neovim 0.12 (0.11.6 also worked) | Everything. Ubuntu's own package may be older, so check the [releases](https://github.com/neovim/neovim/releases) |
| `git`, `curl` | Downloading plugins, talking to the local model |
| A C compiler and the [`tree-sitter` CLI](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) | Building syntax highlighting |
| Node.js with `npm` | The Python and TypeScript language servers |
| `ripgrep` | Searching text in a project |
| A [Nerd Font](https://www.nerdfonts.com) | Icons |

Optional: `chafa` (the dashboard picture), `wl-copy` or `xclip` (system clipboard), `prettier` (formatting web files), Ollama (local AI).

## Install

1. Back up your current config, if you have one:
   ```sh
   mv ~/.config/nvim ~/.config/nvim.backup
   ```
2. Clone this repo:
   ```sh
   git clone https://github.com/inruth/noob-nvim ~/.config/nvim
   ```
3. Run `nvim` and wait. The first start downloads the plugins, builds syntax highlighting and installs the language servers. Restart Neovim when it finishes.
4. For the local AI, install Ollama and download the two models (about 2.2 GB together):
   ```sh
   ollama pull qwen2.5-coder:3b
   ollama pull nomic-embed-text
   ```

If something looks wrong, run `:checkhealth`, `:Lazy` (plugins) or `:Mason` (language servers).

## Keys

`<Space>` is the leader key. Press it and wait to see what is available.

| Key | Action |
|---|---|
| `<Space>sf` / `<Space>/` | Find a file / search text in the project |
| `<Space>e` / `<Space>ss` | File tree / symbols in this file |
| `gd`, then `<C-o>` / `<C-i>` | Go to definition, then jump back / forward |
| `K` / `grr` / `grn` | Show docs / find references / rename |
| `<S-h>` / `<S-l>` | Previous / next buffer |
| `<C-h>` `<C-j>` `<C-k>` `<C-l>` | Move between windows |
| `<A-j>` / `<A-k>` | Move a line or selection down / up |
| `<Space>f` | Format the file (saving never reformats) |
| `<Space>tt` / `<C-\>` | Floating terminal |
| `<Space>cc` / `<Space>ca` | AI chat / AI actions |
| `ga` (with text selected) | Add the selection to the chat |
| `<Space>nf` / `<Space>ns` | New fix note / search fix notes |
| `jk` or `kj` (insert mode) | Leave insert mode |
| `<C-y>` (insert mode) | Accept a completion from the menu |
| `<M-l>` / `<M-i>` (insert mode) | Accept the whole AI suggestion / one line |
| `<M-n>` / `<M-e>` (insert mode) | Ask for a suggestion / dismiss it |

`<M-...>` and `<A-...>` both mean Alt.

## Local AI

- **Loading:** opening a file doesn't load the model. It loads when you first enter insert mode or use the chat, which takes a few seconds, and it unloads when you quit.
- **Memory:** the chat and suggestion model uses about 2.7 GB of video memory. Without a suitable GPU it will be slower.
- **Quality:** this is a small model. Read its suggestions before accepting them, and use the chat rather than inline edits for bigger changes.
- **Another model:** change `model` in the `ollama` line near the top of `init.lua`. As-you-type suggestions need a model that supports fill-in-the-middle.

## Fix notes

Small models give poor answers about problems specific to your setup. Fix notes let yours use solutions you have already found.

1. Press `<Space>nf`, give the problem a title and fill in the headings:
   ```markdown
   # micro-ROS agent cannot open serial port after reboot
   Setup: ROS 2 Humble, Ubuntu 22.04
   Error: Serial port not found. device: /dev/ttyUSB0
   Cause: brltty grabs the USB chip after a reboot
   Fix:
   sudo systemctl mask brltty-udev.service
   Didn't work: adding myself to the dialout group
   ```
2. Ask about a similar problem in the chat (`<Space>cc`). Up to two matching notes are attached automatically, and their names are shown.

Paste the exact error text and include versions in `Setup:`. They help find the right note, and you get a warning when your question names a different version. Matching isn't perfect: if the wrong note is attached, start a new chat.

Notes are plain Markdown files in `~/notes/fixes`, outside this repo.

## Privacy

AI suggestions, chat and fix notes use only the Ollama on your computer. Things to know:

- The chat sends data elsewhere if you switch it to a cloud model or use its web tools.
- Installing and updating plugins, parsers and language servers uses the internet. The TypeScript server may also download type packages for libraries you use.
- Undo history is saved unencrypted in `~/.local/state/nvim/undo`. Files with names that suggest secrets, such as `.env` and `*.pem`, are left out.

## Good to know

- **Saving can run Python files:** if `build123d` appears in the first 15 lines of a `.py` file, saving the file runs it with `python`. This updates a 3D model viewer. Remove the `BufWritePost` block in `init.lua` if you don't want it.
- **FastFont** switches the terminal to a fast-reading font in Markdown, text and org files. To set it up, run `:FastFontSetupTerm` once in WezTerm, then restart WezTerm and Neovim. On Linux this installs the included `Fast_Mono` font, and it adds a few lines to your WezTerm config (the old version is saved next to it as `.fastfont-backup`). If you have `Fast_Serif`, that is used instead; it isn't included because its license doesn't allow it. Without the setup, or in another terminal, your font stays as it is. To turn FastFont off, remove the `require("fastfont")` block in `init.lua`.

## Files

| File | Contents |
|---|---|
| `init.lua` | Options, plugins and keys |
| `lua/fixnotes.lua` | Fix notes lookup |
| `lua/fastfont/init.lua` | Reading font switcher |
| `fonts/` | `Fast_Mono` and its license |
| `wezterm.lua` | My WezTerm settings, as an optional example. Neovim doesn't read it; to use it, copy it to `~/.wezterm.lua` |
| `lazy-lock.json` | Exact plugin versions |
| `dashboard.png` | Start screen picture |

## License

[MIT](LICENSE), except `fonts/Fast_Mono.ttf`, which is under the [SIL Open Font License](fonts/OFL.txt). The plugins it downloads have their own licenses.
