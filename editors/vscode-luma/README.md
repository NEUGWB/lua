# Luma for VS Code

This extension highlights `.luma` files using the language's current syntax:
`fun`, `null`, array literals, arrow functions, compound assignments,
triple-quoted strings, and both triple-quoted and bracketed long comments.
It also configures comment toggling and bracket/quote pairing. It does not
provide diagnostics, completion, or a language server.

To install locally, copy this `vscode-luma` directory to your VS Code user
extensions directory as `neugwb.luma-language-0.1.0`, then restart VS Code.
The user extensions directory is `%USERPROFILE%\.vscode\extensions` on
Windows and `~/.vscode/extensions` on macOS/Linux.

Alternatively, package this directory with `vsce package` and install the
resulting VSIX using **Extensions: Install from VSIX...**. Open a `.luma`
file and confirm that the language indicator in the lower-right corner says
**Luma**.
