## Sandbox toolchain

- Java 25 (`$JAVA_HOME`), Maven (proxy wired via `/etc/mavenrc`), Ruby + Bundler (`$GEM_HOME`), `sqlite3` CLI (prefer it over Python scripts for querying `.db` files), LibreOffice Writer and Calc (`soffice --headless --convert-to pdf|docx|odt|txt|ods|xlsx <file>`).
- PDFs and images: `pdftoppm` (render a page to an image) and `pdftotext` (poppler-utils); Python `pypdf`, `reportlab` and `PIL` are preinstalled system-wide, and `python3 -m venv --system-site-packages` keeps them available in a venv. Do not `pip install` them.
- Photos and HEIC/HEIF: `exiftool`, `heif-info`, `heif-convert`, `heif-enc` (libheif), ImageMagick (`convert`, `compare`), `/usr/bin/time -v` (peak memory).
- `playwright-cli` with headless Chromium preinstalled. See `playwright-cli --help`.
- Docker Engine runs inside the sandbox (Testcontainers, `docker build`, `spring-boot:build-image`). Images from Docker Hub are allowed; other registries may be blocked.
- If the Context7 MCP server is attached (via the sandbox MCP gateway), use it for current library/framework docs instead of guessing APIs.
- `sudo` is passwordless.

Egress is allow-listed. If a download is blocked, report the host instead of retrying elsewhere.
Run the project's checks (e.g. `mvn -q verify`) before reporting a task done.
