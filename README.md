# claude-with-tools

Docker Sandbox (v3 kit) running Claude Code, for:

- **Java development**: JDK 25, Maven, Docker Engine (Testcontainers, `docker build`)
- **Scripting and data**: Ruby/Bundler, Python 3 (venv), `sqlite3`
- **Web testing**: Playwright CLI + headless Chromium
- **Office documents**: LibreOffice Writer and Calc, headless conversion
- **PDFs and images**: poppler (`pdftoppm`, `pdftotext`), pypdf, reportlab, Pillow
- **Photos and HEIC**: exiftool, libheif (`heif-info`, `heif-convert`, `heif-enc`), ImageMagick
- **Library docs**: Context7 MCP server, through the sandbox MCP gateway (registered on the host, see below)

One kit, reused for every project: each project gets its own sandbox.

## Prerequisites (once)

```bash
sbx login                      # Docker account
sbx secret set anthropic       # console API key or Claude login; check with `sbx secret ls`
```

The credential stays on the host: the sandbox only holds a `proxy-managed`
placeholder and the sandbox proxy injects the real token on calls to Anthropic.
No `/login` is needed inside the sandbox (and don't set `ANTHROPIC_API_KEY` there).

Register Context7 once on the host. The sandbox MCP gateway exposes it to Claude;
MCP servers are host-side state, not part of the kit:

```bash
sbx mcp add context7 --url https://mcp.context7.com/mcp
sbx mcp ls
```

Optional API key (higher rate limits), kept on the host and injected by the gateway:

```bash
sbx mcp rm context7
sbx mcp add context7 --url https://mcp.context7.com/mcp \
  --header 'CONTEXT7_API_KEY: ${api-key}'
sbx secret set mcp:context7:api-key
```

Attach it to each sandbox once (persists across restarts, and other servers can be
loaded the same way):

```bash
sbx mcp load context7 --sandbox <project>
```

Clone the kit to a fixed place:

```bash
git clone https://github.com/christ-off/claude-with-tools ~/sbx-kits/claude-with-tools
```

Update later with `git -C ~/sbx-kits/claude-with-tools pull`, then recreate sandboxes
that should pick up the change.

## Drawbacks

The sandbox runs Linux, while your host may be macOS. Native npm modules install a
binary per OS and CPU, so a `node_modules` installed on the host can fail inside the
sandbox.

Example: Vitest depends on rolldown, which ships a separate native binary per platform.
A `node_modules` installed on an Apple Silicon Mac only contains
`@rolldown/binding-darwin-arm64`, but the Linux aarch64 sandbox needs
`@rolldown/binding-linux-arm64-gnu`.

Fix: run `npm install` inside the sandbox (or delete `node_modules` first) so the
Linux binaries are installed. Note this overwrites the host's `node_modules`, so you
may need to reinstall on the host afterwards.

## Start a new sandbox

```bash
sbx run --name <project> ~/sbx-kits/claude-with-tools ~/code/<project>
```

- `--name`: sandbox name, used to reattach later.
- Last argument: project directory, mounted read-write at the same path.
  Omit it to mount the current directory.

First run:

1. `sbx` builds the kit image (several minutes; later runs reuse the build).
2. Approve the kit's request to use the `anthropic` secret.
3. Claude Code starts in the project.


## Check a new sandbox

```bash
sbx exec <project> bash -c 'java -version && mvn -v && ruby -v && sqlite3 --version && soffice --version && pdftoppm -v && exiftool -ver && heif-enc --version && python3 -c "import pypdf, reportlab, PIL" && docker info --format "{{.ServerVersion}}" && playwright-cli --help >/dev/null && echo OK'

# credential is proxied: prints sk-ant-oat01-proxy-managed (OAuth) and no warning in Claude Code
sbx exec <project> bash -c "jq -r '.claudeAiOauth.accessToken' ~/.claude/.credentials.json"
```

## Day-to-day

```bash
sbx run --name <project>            # reattach (from any directory)
sbx exec -it <project> bash         # shell inside the sandbox
sbx ls                              # list sandboxes
sbx stop <project>                  # stop (state kept)
sbx rm <project>                    # delete (project files on host are kept)
sbx ports <project> --publish 8080  # expose a port (e.g. Spring Boot on 8080)
```

State inside a sandbox (`~/.m2`, Docker images, Claude history) survives stop/start
and is lost on `sbx rm`.

## Network

Egress is allow-listed in `claude-with-tools.yaml` (Anthropic, Maven Central,
RubyGems, npm, Playwright CDN, GitHub, Docker Hub). If something is blocked:

```bash
sbx policy allow network "ghcr.io:443"     # quick, host-wide
```

or add the host to `claude-with-tools.yaml` (applies to sandboxes created afterwards).

## Updating

- **Claude Code**: unpinned; each sandbox auto-updates. Force: `sbx exec <project> claude update`.
  To hold a release, set `args.claude.default` to a version and recreate the sandbox.
- **Kit changes** (tools, versions, allowlist, credentials): edit the kit, then `sbx rm <project>`
  and start it again as above. Credentials are resolved at create, so a changed
  `anthropic` secret also needs a recreate.

## Files

| File | Purpose |
|---|---|
| `claude-with-tools.dockerfile` | Image: base `claude-code-docker` + tools |
| `claude-with-tools.yaml` | Kit descriptor: args, network, credential |
| `context.md` | Instructions given to Claude (CLAUDE.md) |
| `files/mavenrc` | Routes Maven through the sandbox proxy |

## Scripts

Helpers in `etc/`. The `sbx_create.sh` and `sbx_run_*.sh` scripts take the sandbox name as their argument, e.g.
`etc/sbx_run_bash.sh my-project`.

| Script | What it does |
|---|---|
| `sbx_auth_gh.sh` | Stores your host `gh` token as the `github` secret |
| `sbx_create.sh` | Removes the sandbox if it exists, then creates it from this kit |
| `sbx_run_bash.sh` | Opens a shell in a sandbox |
| `sbx_run_cloud.sh` | Reattaches using the Anthropic API |
| `sbx_run_local.sh` | Reattaches using your local LLM |

## Local LLM

Run a claude sandbox pointing to local running LLM 

`--disallowedTools LSP` is suggested by [oMLX](https://omlx.ai): a tool added mid-session forces the
server to reprocess the whole conversation ([why](https://github.com/jundot/omlx/issues/2333#issuecomment-5061509233)).

```sbx run --name <project> -e ANTHROPIC_BASE_URL='http://host.docker.internal:8000' -e ANTHROPIC_AUTH_TOKEN='6666' -e ANTHROPIC_DEFAULT_OPUS_MODEL='Qwen4-35B-A3B-oQ8e-mtp' -e ANTHROPIC_DEFAULT_SONNET_MODEL='Qwen4-35B-A3B-oQ8e-mtp' -e ANTHROPIC_DEFAULT_HAIKU_MODEL='Qwen4-35B-A3B-oQ8e-mtp' -e API_TIMEOUT_MS=3000000 -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 -- --disallowedTools LSP```