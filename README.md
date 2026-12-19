# RianCAD · 0.1.0 developer preview

![RianCAD console demo](docs/demo.gif)

A React setup console and Windows per-user installer for Claude Desktop (not Claude Code). **Not a signed release. Do not redistribute to clients until the [Windows matrix](docs/TESTED.md) passes.** [Three-step quick start and troubleshooting](kit/README.txt).

## Layout and development

- `src/`: installer console, profile selector, documentation, diagnostics. `npm ci`, `npm run dev`, `npm run build`. Serve the whole `dist` directory, including ZIPs, via HTTP. A browser cannot install Windows apps or inspect COM. Selection occurs before download; INSTALL.bat has a single permission prompt, not a second menu.
- `kit/`: batch entry points and Windows PowerShell 5.1 scripts. `public/kit.zip` is the common payload. The console merges it locally with exactly one `public/profiles/*.zip` snapshot. Normal users need no Git or package manager. ZIP integrity metadata is not a signature: only use a trusted build.
- `server.py`: original MIT Core, Python 3.12, FastMCP stdio, pywin32. No listener. Tools cover connection/status, file operations, geometry, layers, entity selection/transforms, JSON/XLSX export, PDF text, calibration and numerical reports. No unrestricted Lisp/command bridge or purge. No automated PDFIMPORT/PDFATTACH; uses pypdf rather than PyMuPDF, no OCR. Plot/DXF require native verification. Save As changes active drawing. Edits require a clean DWG in the export folder and create a disk backup; save backs up the previous disk state. No guarantee of rollback of partial COM operations. Use UNDO or recover the backup. New exports never overwrite. Confirmation flags are not an independent human permission system. Use trusted files only. The export guard is not an OS sandbox.
- `pack.py` and `bundle.py`: generate the common kit and pinned profile ZIPs, verify embedded files and regenerate SHA-256 manifests. `scripts/build.sh` checks out the exact upstream commits, generates every package, validates the manifest, and runs the Vite build. Vercel uses this script through `vercel.json`; GitHub Actions runs the same build on pushes, pull requests and manual dispatch. Do not remove the generated ZIPs from the build output. Committed `public/profiles/*.txt` are hash-locked cp312 Windows wheel sets; regenerate only during dependency review.

## Profiles and limitations

U-C4N, puran-water and daobataotie snapshots are MIT. puran-water uses offline ezdxf only, not a live bridge. AnCode666 multiCAD-mcp is Apache-2.0; installer changes output restrictions and disables the stdio dashboard in its installed copy. For upstream dev only use `uv sync --frozen --extra dev --python 3.12`. Installation instead uses the reviewed requirements hashes and verifies all included files, including server.py and uv.lock where present. Third-party profiles do NOT inherit Core safety or networking behavior. No Erik Blasko code is bundled or offered: no approved official URL/hash, EULA acceptance flow or verified cp314 wheel set yet.

The preview ships local snapshots, not a remote GitHub release fetcher. Pinned x64 MSIX and Python installer hashes come from Microsoft winget manifests (Anthropic.Claude 6.28899.6, Python.Python.3.12 3.12.10), uv 0.8.22 from PyPI. No winget or floating installer fallback. Existing per-user Python312 is reused. OS policy, signature restrictions, redirects, already-installed Python in other locations and MSIX prerequisites can prevent setup. PowerShell config edits are atomic per file, not transactional across profiles. A fresh stage is used on repair; old stages stay until uninstall. No AutoCAD trusted path is created. AUMID and handshake detection need real-device validation. Logs contain sensitive paths; redact before sharing.

## Release gate

Do not publish the developer ZIP as a signed installer. Before release: review profiles and licenses, complete the matrix, test setup and rollback on clean machines, review PSScriptAnalyzer output, sign scripts, attach a recorded demo, publish immutable assets, SHA256SUMS and release notes at a reviewed semantic tag. Add approved release URL and independent digest to bootstrap before deployment. GitHub publication, signing and hardware testing require the maintainer.
