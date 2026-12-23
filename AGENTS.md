# Universal HDL quality

Delegate all VHDL, Verilog and SystemVerilog coding-standard work to the
`hdl-formatter` custom agent. Use UHDL 3.0.0 from the single global installation
at ${CODEX_HOME:-~/.codex}/hdl-standard. Its formatting and naming profile is
mandatory across repositories. Do not substitute project-specific formatter
settings. Maintain project-specific compile dialect, build commands, hierarchy,
dependencies and behavioral constraints. Report genuine conflicts and exceptions.

Use FULL for comprehensive processing; use CHECK or DIFF for no source edits.
Add technical English comments, name processes and generate scopes, organize
declarations by dependency and update all affected references.
Run the global locked formatter, independently check replay and idempotence,
then run the project's before/after validation. Record actual verification.

Merge these instructions into an existing AGENTS.md; never replace unrelated
project instructions.

Require one identifier per complete object declaration and one declaration per
physical line (DECL-01/02/03). Run the global hdl-audit.py before and after the
locked format pass. Correct NAM-01/NAM-02 violations, verify every rename with
scope-aware reference resolution and project validation, and report AUD-01
review items and any uncovered declarations; no recognized-subset pass alone
establishes complete compliance.
