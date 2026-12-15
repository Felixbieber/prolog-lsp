# Generic LSP Library in Prolog

A Language Server Protocol (LSP) framework implemented in SICStus Prolog.

## Prerequisites

- SICStus Prolog (tested with release 4.10.1)

## Project Structure

`src/` - core library modules

`test/` - Unit tests for individual library modules

`deps/` - Third-party dependencies (JSON parser)

`testserver/` - test/example server that utilizes the library, see [testserver/README.md](testserver/README.md) for more

## Quick Start

1. Load the API module (`lsp.pl`) in your language server.
2. Register your LSP handlers (at minimum `initialize`). See [src/README.md](src/README.md) for details.
3. Start the server loop with `lsp_start/0`.
4. Launch the server via your LSP client using the following command, where your server's entry predicate
replaces `start` and your server file replaces `my_server.pl`.

```bash
SP_CTYPE=utf8 sicstus --noinfo --nologo -l my_server.pl --goal "start, halt."
```
