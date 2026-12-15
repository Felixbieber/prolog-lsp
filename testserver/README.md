## Running the test server

Launch the server via an LSP client using the following command (replace `test_server.pl` with the path to test_server.pl if running from outside of `testserver/`)

```bash
SP_CTYPE=utf8 sicstus --noinfo --nologo -l test_server.pl --goal "start, halt."
```

## VS Code quick setup example

1. Clone Microsoft's `vscode-extensions-samples` repository (https://github.com/microsoft/vscode-extension-samples/tree/main/lsp-sample)
2. Replace the serverOptions in `vscode-extensions-samples/lps-sample/client/src/extensions.ts` (lines 26-32) with the following (replace sicstuspath with the path to your installed SICStus instance and server_path with the absolute path to test_server.pl):

```bash
let serverOptions: ServerOptions = {
    run: { 
        command: 'sicstuspath', 
        args: ['--nologo', '-l', 'server_path', '--goal', 'start_server, halt.']
    },
    debug: { 
        command: 'sicstuspath', 
        args: ['--nologo', '-l', 'server_path', '--goal', 'start_server, halt.']
    }
};
```

3. Follow the steps at the bottom of the readme in `lsp-sample/`