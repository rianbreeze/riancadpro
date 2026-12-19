RianCAD 0.1.0 - unsigned developer preview, NOT a qualified Windows release

Quick start (test PC only)
1. Extract the whole trusted ZIP to a short local path. Check SELECTED.txt.
2. Save work. Double-click INSTALL.bat. Review and answer Y. Allow the
   downloads and Claude Desktop restart. Sign in if prompted. If Windows
   policy blocks the unsigned scripts, stop; use a reviewed signed build.
3. Open full AutoCAD and a blank, unsaved drawing. Run TEST.bat and
   discard the test drawing. In Claude Desktop ask: "Check AutoCAD status,
   list my drawings and report the active drawing's units. Do not edit."
   For puran-water ask for a DXF instead: this profile does not drive COM.

Windows x64 10 (19041+) / 11 intended; full AutoCAD 2018-2026 targeted.
AutoCAD LT unsupported. No combinations certified. Use disposable files.
For Core edits, save a clean DWG into %USERPROFILE%\Documents\RianCAD Exports
first. Save pending edits between calls. Do not enable macros from drawings.
Backups and riancad.jsonl are in the same folder. Check results before saving.
Third-party profiles are separate products with different permissions and
may write outside this directory or expose commands. Review their sources.

Troubleshooting
- Use the same non-elevated account for AutoCAD and Claude Desktop.
- TEST.bat requires an empty, unsaved drawing and no dialogs. It changes the
  drawing temporarily. It only tests COM, not a server or Claude.
- Settings > Developer in Claude Desktop: look for riancad. If missing, run
  FIX-CONFIG.bat. It restarts Claude. Review the setup transcript:
  %LOCALAPPDATA%\RianCAD\setup.log
- Claude config roots (check both):
  %APPDATA%\Claude
  %LOCALAPPDATA%\Packages\Claude_*\LocalCache\Roaming\Claude
  Beside claude_desktop_config.json look for .bak files and
  logs\mcp-server-riancad.log. Invalid JSON is not replaced. Ask support.
- If no handshake is found in 90s, check sign-in, Developer settings and
  logs. A log format change can prevent automatic confirmation.
- A hash mismatch stops setup. Do not bypass it. Contact the maintainer.
- Reinstall from a fresh extracted kit to repair or switch profiles.
  Quit Claude fully before UNINSTALL.bat. Python, Claude, user exports,
  dependency caches and configuration backups remain. No trusted paths added.
- Send support: versions, package type, profile, TEST.bat result, redacted
  setup transcript and recent server log. Never send keys or drawing data.
