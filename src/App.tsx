import { sha256 } from "@noble/hashes/sha256";
import { bytesToHex } from "@noble/hashes/utils";
import checksums from "./checksums.json";
import { useState } from "react";
import { unzipSync, zipSync, strToU8, strFromU8 } from "fflate";
import {
  ArrowUpRight,
  BookOpen,
  Box,
  Boxes,
  Check,
  ChevronDown,
  ChevronRight,
  CircleHelp,
  Copy,
  Download,
  ExternalLink,
  FileArchive,
  FolderOpen,
  Layers3,
  LoaderCircle,
  Package,
  Play,
  ShieldCheck,
  SquareTerminal,
  Wrench,
  X,
  Triangle,
  Waypoints,
  Hexagon,
  Monitor,
  FileText,
} from "lucide-react";

const servers = [
  [
    "link",
    "RianCAD Core",
    "Native AutoCAD automation with built-in safeguards.",
    "0.1.0",
    "RianCAD",
    "",
    "#ed560d",
  ],
  [
    "pro",
    "AutoCAD MCP Pro",
    "Dual-engine support for live COM and offline DXF.",
    "1.8.1",
    "U-C4N/Autocad-MCP",
    "fb2d517ed0442b3d44b3c8fe7dd6cfcc7c915896",
    "#2563eb",
  ],
  [
    "water",
    "AutoCAD MCP",
    "Offline DXF generation and editing, without live COM.",
    "3.2.0",
    "puran-water/autocad-mcp",
    "4e5aa9c6480a2096f739ff191cc5b25306c90281",
    "#079e89",
  ],
  [
    "cad",
    "CAD-MCP",
    "Drawing, query and editing across CAD platforms.",
    "2.0.0",
    "daobataotie/CAD-MCP",
    "daf7502951175e01aba9126a702400186ba2d4f9",
    "#7954dc",
  ],
  [
    "multi",
    "multiCAD-mcp",
    "COM integration for AutoCAD, ZWCAD and BricsCAD.",
    "0.2.0",
    "AnCode666/multiCAD-mcp",
    "d724ee4cbc49dffc0f51f61608d02dbc5e1ed3a8",
    "#334155",
  ],
];
const links = ["Installer", "Quick start", "Diagnostics"];
const prompts = [
  "Check my AutoCAD connection and report the active drawing and units.",
  "List the layers in my active drawing. Do not modify anything.",
  "Draw a circle with radius 25 at the origin in my blank drawing.",
];
const steps = [
  [
    "Extract the ZIP",
    "Download the selected package. Right-click it in File Explorer, choose Extract All, then open the extracted RianCAD folder.",
  ],
  [
    "Run INSTALL.bat",
    "Save your work and close any active Claude chats. Double-click INSTALL.bat, review the selected profile and answer Y. Allow time for downloads and Claude Desktop to restart. Sign in if needed.",
  ],
  [
    "Open AutoCAD and talk to Claude",
    "For live COM, open a disposable drawing in full AutoCAD. For RianCAD Core edits, first save it in Documents/RianCAD Exports. For puran-water, ask for a DXF instead. In a new Claude Desktop chat, try the prompts below. Approve only actions you understand. Check the result in AutoCAD.",
  ],
];
const fixes = [
  [
    "COM connection fails",
    "Open full AutoCAD, dismiss dialogs, and open a disposable drawing. Run TEST.bat from the extracted folder at the same privilege level as AutoCAD. AutoCAD LT is not supported.",
  ],
  [
    "Server missing in Claude",
    "Run FIX-CONFIG.bat from the extracted folder. Check Claude Desktop → Settings → Developer for riancad. If the server fails, inspect logs\\mcp-server-riancad.log beside the active configuration.",
  ],
  [
    "Download or checksum fails",
    "Stop. Do not bypass verification. Check connectivity and download a fresh kit. If the error repeats, report the failed filename and hashes.",
  ],
  [
    "Repair or switch servers",
    "Save your work, then run INSTALL.bat from the new package. Only the riancad entry is replaced. Other MCP servers and preferences are preserved.",
  ],
  [
    "Uninstall RianCAD",
    "Quit Claude Desktop, then run UNINSTALL.bat. This leaves Claude, Python, exported drawings and configuration backups in place.",
  ],
];
function Logo() {
  return (
    <svg width="36" height="38" viewBox="0 0 36 38" fill="#fb590b">
      <path d="M18 0 35 9.5 28.5 13.3 18 7.5 7.5 13.5v11L18 30.5 28.5 24.6 35 28.5 18 38 1 28.4V9.6Z" />
      <path d="m18 11 7.1 4v8L18 27l-7-4v-8Z" />
    </svg>
  );
}
function Windows() {
  return (
    <svg width="16" height="16" viewBox="0 0 16 16" fill="currentColor">
      <path d="M0 2.3 6.5 1.4v6H0zm7.4-1L16 0v7.4H7.4zM0 8.3h6.5v6.2L0 13.6zm7.4 0H16V16l-8.6-1.3z" />
    </svg>
  );
}
async function getZip(path: string) {
  const r = await fetch(path);
  if (!r.ok) throw Error();
  const bytes = new Uint8Array(await r.arrayBuffer());
  if (bytesToHex(sha256(bytes)) !== checksums[path as keyof typeof checksums])
    throw Error("checksum");
  return unzipSync(bytes);
}
function App() {
  const [selected, select] = useState(0),
    [tab, setTab] = useState(0),
    [dev, toggle] = useState(false),
    [modal, show] = useState(""),
    [busy, setBusy] = useState(false),
    [copied, copy] = useState("");
  const [id, name, , version, repo, rev] = servers[selected];
  function nav(i: number) {
    setTab(i);
    show("");
    window.scrollTo(0, 0);
  }
  async function download() {
    setBusy(true);
    try {
      const [base, profile] = await Promise.all([
        getZip("kit.zip"),
        getZip(`profiles/${id}.zip`),
      ]);
      if (
        !base["INSTALL.bat"] ||
        JSON.parse(strFromU8(profile["profile.json"])).id !== id
      )
        throw Error();
      const bundle: Record<string, Uint8Array> = {};
      for (const [k, v] of Object.entries(base)) bundle["RianCAD/" + k] = v;
      for (const [k, v] of Object.entries(profile))
        bundle["RianCAD/source/" + k] = v;
      bundle["RianCAD/SELECTED.txt"] = strToU8(
        `${name} ${version}\r\n${repo} ${rev}`,
      );
      const url = URL.createObjectURL(
        new Blob([new Uint8Array(zipSync(bundle))], {
          type: "application/zip",
        }),
      );
      const a = document.createElement("a");
      a.href = url;
      a.download = `RianCAD-${id}-${version}.zip`;
      a.click();
      setTimeout(() => URL.revokeObjectURL(url), 30000);
      show("Next steps");
    } catch {
      show("Download failed");
    } finally {
      setBusy(false);
    }
  }
  const guide = (
    <div className="steps">
      {steps.map(([a, b], i) => (
        <article key={a}>
          <i>{i + 1}</i>
          <div>
            <h3>{a}</h3>
            <p>{b}</p>
          </div>
        </article>
      ))}
    </div>
  );
  return (
    <>
      <header>
        <div className="wrap bar">
          <button className="brand" onClick={() => nav(0)}>
            <Logo />
            RianCAD
          </button>
          <span className="ver">v0.1.0</span>
          <nav>
            {links.map((l, i) => (
              <button
                key={l}
                className={tab === i ? "active" : ""}
                onClick={() => nav(i)}
              >
                {l}
              </button>
            ))}
          </nav>
          <div className="right">
            <button onClick={() => show("Documentation")}>
              <BookOpen size={17} />
              <span>Docs</span>
            </button>
            <b />
            <button
              role="switch"
              aria-checked={dev}
              onClick={() => toggle(!dev)}
            >
              <SquareTerminal size={17} />
              <span>Developer mode</span>
              <em className={dev ? "on" : ""} />
            </button>
          </div>
        </div>
      </header>
      {tab === 0 ? (
        <>
          <section className="hero">
            <div className="wrap drawing">
              <div className="intro">
                <small>
                  <u /> MCP INSTALLER
                </small>
                <h1>
                  Connect AutoCAD
                  <br />
                  to Claude Desktop<span>.</span>
                </h1>
                <p>
                  Built for architects, civil engineers &amp; CAD professionals.
                  <br className="wide" /> Choose an MCP server and generate a one-click installer for Windows.
                </p>
                <div className="meta">
                  <Windows /> Windows 10 / 11 <b />
                  <ShieldCheck size={17} /> No admin required
                </div>
              </div>
              <div className="diagram">
                <img
                  src="architects-civil-cad.png"
                  alt="Architects reviewing architectural plans and civil CAD drawings in a design studio"
                />
                <svg className="axis" viewBox="0 0 80 74">
                  <path
                    d="M35 8V45L68 62M35 45 6 61"
                    stroke="currentColor"
                    fill="none"
                  />
                  <path d="m32 13 3-8 3 8M62 56l9 7-11-2M12 55l-9 8 11-3" />
                  <text x="32" y="6">
                    Z
                  </text>
                  <text x="70" y="71">
                    X
                  </text>
                  <text x="0" y="72">
                    Y
                  </text>
                  <circle cx="35" cy="45" r="3" fill="#ff5c00" />
                </svg>
                <small>
                  FIG. 01 <span>/</span> ARCHITECTS &amp; CIVIL CAD
                </small>
              </div>
              <i className="cross c1" />
              <i className="cross c2" />
            </div>
          </section>
          <main className="wrap gridlayout">
            <section>
              <div className="title">
                <Layers3 />
                <h2>Select MCP server</h2>
                <span className="count">05 OPTIONS</span>
              </div>
              <div className="list" role="radiogroup" aria-label="MCP server">
                {servers.map(([k, n, d, v, r, hash, color], i) => {
                  const Icon = [Box, Triangle, Waypoints, Boxes, Hexagon][i];
                  return (
                    <button
                      key={k}
                      className={"row " + (selected === i ? "chosen" : "")}
                      role="radio"
                      aria-checked={selected === i}
                      onClick={() => select(i)}
                    >
                      <i className="radio" />
                      <div
                        className="symbol"
                        style={{ color, backgroundColor: color + "0e" }}
                      >
                        {i === 0 ? (
                          <Logo />
                        ) : (
                          <Icon size={27} strokeWidth={2.1} />
                        )}
                      </div>
                      <div className="details">
                        <h3>
                          {n} {i === 0 && <strong>Recommended</strong>}
                        </h3>
                        <p>{i === 0 ? d : `${r.split("/")[0]} · ${d}`}</p>
                        {dev && (
                          <code>
                            {hash
                              ? `${r} @ ${hash.slice(0, 10)}`
                              : "Local source · MIT · Python 3.12"}
                          </code>
                        )}
                      </div>
                      <label>v{v}</label>
                    </button>
                  );
                })}
              </div>
              <button className="help" onClick={() => show("Server guide")}>
                <CircleHelp size={16} />
                Which server should I choose?
                <ChevronRight size={15} />
              </button>
            </section>
            <aside>
              <div className="title">
                <Package />
                <h2>Installation package</h2>
              </div>
              <div className="specs">
                {[
                  ["MCP server", name],
                  ["Target app", "Claude Desktop"],
                  ["Platform", "Windows x64"],
                  ["Install scope", "Current user"],
                ].map(([l, v]) => (
                  <div key={l}>
                    {l}
                    <span>{v}</span>
                  </div>
                ))}
              </div>
              {dev && (
                <div className="debug">
                  <code>
                    {repo}
                    <br />
                    {rev || "Local build"}
                    <br />
                    Python 3.12 · stdio · riancad
                  </code>
                  <a href={`profiles/${id}.txt`} target="_blank">
                    View dependency hashes <ExternalLink size={13} />
                  </a>
                  {rev && (
                    <a
                      href={`https://github.com/${repo}/tree/${rev}`}
                      target="_blank"
                    >
                      View source <ArrowUpRight size={13} />
                    </a>
                  )}
                </div>
              )}
              <button className="primary" onClick={download} disabled={busy}>
                {busy ? <LoaderCircle /> : <Download />}
                {busy ? "Preparing ZIP…" : "Download installer"}
              </button>
              <div className="under">
                <FileArchive size={15} /> ZIP package <span>·</span> Includes
                INSTALL.bat
              </div>
              <div className="note">
                <ShieldCheck size={18} />{" "}
                <div>
                  Developer preview · Windows testing pending.{" "}
                  <button onClick={() => show("Requirements")}>
                    Requirements
                  </button>
                </div>
              </div>
            </aside>
          </main>
        </>
      ) : (
        <main className="wrap page">
          <small>
            <u /> RIANCAD / 0{tab + 1}
          </small>
          <h1>
            {links[tab]}
            <span>.</span>
          </h1>
          {tab === 1 ? (
            <>
              {guide}
              <h2>Try in Claude Desktop</h2>
              {prompts.map((t) => (
                <button
                  className="prompt"
                  key={t}
                  onClick={async () => {
                    try {
                      await navigator.clipboard.writeText(t);
                      copy(t);
                    } catch {
                      window.prompt("Copy this prompt", t);
                    }
                  }}
                >
                  {t}
                  {copied === t ? <Check /> : <Copy />}
                </button>
              ))}
            </>
          ) : (
            <>
              <p>
                Local diagnostics run from the extracted Windows folder. This
                page cannot inspect your PC.
              </p>
              <code className="log">%LOCALAPPDATA%\RianCAD\setup.log</code>
              {fixes.map(([a, b]) => (
                <details key={a}>
                  <summary>
                    <Wrench size={18} />
                    {a}
                    <ChevronDown size={18} />
                  </summary>
                  <p>{b}</p>
                </details>
              ))}
            </>
          )}
          <button className="primary" onClick={() => nav(0)}>
            Back to installer
          </button>
        </main>
      )}
      <footer className="wrap">
        RianCAD / Developer preview{" "}
        <button onClick={() => show("Requirements")}>
          System requirements <ArrowUpRight size={14} />
        </button>
      </footer>
      {modal && (
        <div
          className="overlay"
          onClick={() => show("")}
          onKeyDown={(e) => {
            if (e.key === "Escape") show("");
          }}
        >
          <section
            role="dialog"
            aria-modal="true"
            aria-label={modal}
            onClick={(e) => e.stopPropagation()}
          >
            <button
              autoFocus
              className="close"
              aria-label="Close"
              onClick={() => show("")}
            >
              <X />
            </button>
            <h2>{modal}</h2>
            {modal === "Next steps" ? (
              <>
                {guide}
                <button className="primary" onClick={() => nav(1)}>
                  Open quick start <ChevronRight />
                </button>
              </>
            ) : modal === "Download failed" ? (
              <p>
                Package unavailable or SHA-256 verification failed. Refresh the
                page and retry. If this repeats, contact the maintainer.
              </p>
            ) : modal === "Documentation" ? (
              [
                "Quick start",
                "Diagnostics",
                "Requirements",
                "Server guide",
              ].map((t, i) => {
                const Icon = [Play, Wrench, Monitor, FolderOpen][i];
                return (
                  <button
                    key={t}
                    className="prompt"
                    onClick={() => (i < 2 ? nav(i + 1) : show(t))}
                  >
                    <Icon />
                    {t}
                    <ChevronRight />
                  </button>
                );
              })
            ) : modal === "Server guide" ? (
              <>
                {servers.map(([, n, d, , r, h]) => (
                  <article key={r}>
                    <FileText size={18} />
                    <div>
                      <h3>{n}</h3>
                      <p>{d}</p>
                      {h && (
                        <a
                          href={`https://github.com/${r}/tree/${h}`}
                          target="_blank"
                        >
                          {r} ↗
                        </a>
                      )}
                    </div>
                  </article>
                ))}
                <p>
                  Third-party tools have separate permissions and safety
                  policies. Erik Blasko’s proprietary profile is unavailable
                  pending a verified release and EULA.
                </p>
              </>
            ) : (
              <p>
                Windows 10 (build 19041+) or 11, x64, with internet access and a
                Claude account. Full AutoCAD 2018–2026 is the target, not a
                verified compatibility list. AutoCAD LT is unsupported. Use
                disposable files only. Third-party profiles do not inherit
                RianCAD Core safeguards. Installation is per user; managed PC
                policies may block MSIX or PowerShell.
              </p>
            )}
          </section>
        </div>
      )}
    </>
  );
}
export default App;
