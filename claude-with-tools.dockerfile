# syntax=docker/dockerfile:1.7
# Claude Code sandbox image, for:
#   Java development (JDK 25, Maven, Docker) | scripting and data (Ruby, Python, sqlite3)
#   web testing (Playwright, Chromium) | office documents (LibreOffice Writer, Calc)
#   PDFs and images (poppler, pypdf, reportlab, Pillow)
#   photos and HEIC (exiftool, libheif, ImageMagick)
#   Claude Code skills (mattpocock-skills plugin)
FROM docker/sandbox-templates:claude-code-docker

ARG JAVA_MAJOR=25
ARG MAVEN_VERSION=3.10.3
ARG PLAYWRIGHT_BROWSERS="chromium"

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Java (Ubuntu build: uses system cacerts, so it trusts the sandbox proxy CA) + Ruby
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      "openjdk-${JAVA_MAJOR}-jdk-headless" ca-certificates-java \
      ruby-full build-essential libyaml-dev libffi-dev zlib1g-dev unzip sqlite3 \
 && JDK="/usr/lib/jvm/java-${JAVA_MAJOR}-openjdk-$(dpkg --print-architecture)" \
 && ln -sfn "$JDK" /usr/lib/jvm/java-current \
 && for t in java javac jar jshell keytool; do update-alternatives --set "$t" "$JDK/bin/$t" || true; done \
 && rm -rf /var/lib/apt/lists/*

# LibreOffice (headless document conversion: soffice --headless --convert-to pdf ...)
# + PDF and image tooling (poppler CLI, Python libraries from apt, no pip at runtime)
# + photo/HEIC tooling. The libheif plugins are only Recommends, so name them: libde265 decodes, x265 encodes
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      libreoffice-writer libreoffice-calc fonts-liberation fonts-dejavu-core \
      poppler-utils python3-pypdf python3-reportlab python3-pil python3-venv \
      libimage-exiftool-perl libheif-examples libheif-plugin-libde265 libheif-plugin-x265 imagemagick time \
 && rm -rf /var/lib/apt/lists/*

# Maven (checksum-verified) + proxy shim
RUN url="https://archive.apache.org/dist/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz" \
 && curl -fsSLo /tmp/m.tgz "$url" && curl -fsSLo /tmp/m.sha "$url.sha512" \
 && echo "$(cut -d' ' -f1 /tmp/m.sha)  /tmp/m.tgz" | sha512sum -c - \
 && mkdir -p /opt/maven && tar -xzf /tmp/m.tgz -C /opt/maven --strip-components=1 \
 && ln -sf /opt/maven/bin/mvn /usr/local/bin/mvn && rm -f /tmp/m.*
COPY files/mavenrc /etc/mavenrc

ENV JAVA_HOME=/usr/lib/jvm/java-current \
    MAVEN_HOME=/opt/maven \
    NPM_CONFIG_PREFIX=/usr/local/share/npm-global \
    GEM_HOME=/home/agent/.local/share/gem \
    PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright \
    IS_SANDBOX=1
ENV PATH=$JAVA_HOME/bin:$MAVEN_HOME/bin:$GEM_HOME/bin:$NPM_CONFIG_PREFIX/bin:/home/agent/.local/bin:$PATH

RUN mkdir -p "$NPM_CONFIG_PREFIX" "$GEM_HOME" "$PLAYWRIGHT_BROWSERS_PATH" \
 && chown -R agent:agent "$NPM_CONFIG_PREFIX" /home/agent/.local

# Playwright CLI (as agent) + browsers & OS deps (as root, shared path)
USER agent
RUN npm install -g @playwright/cli@latest
USER root
RUN apt-get update \
 && for b in $PLAYWRIGHT_BROWSERS; do playwright-cli install-browser --with-deps "$b"; done \
 && chmod -R a+rX "$PLAYWRIGHT_BROWSERS_PATH" \
 && rm -rf /var/lib/apt/lists/*

# Claude Code — last layer so a version bump rebuilds only this
USER agent
ARG CLAUDE_VERSION=stable
RUN curl -fsSL https://claude.ai/install.sh | bash -s -- "$CLAUDE_VERSION" \
 && claude --version

# Skills: Matt Pocock's marketplace, baked into the image (runs as agent)
RUN claude plugin marketplace add https://github.com/mattpocock/skills.git \
 && claude plugin install mattpocock-skills@mattpocock

# Smoke test + launch
WORKDIR /home/agent/workspace
RUN docker --version && java -version && mvn -v && ruby -v && sqlite3 --version && soffice --version && test -x /usr/lib/libreoffice/program/scalc && pdftoppm -v && python3 -c 'import pypdf, reportlab, PIL' && playwright-cli --help >/dev/null && claude plugin list | grep -q mattpocock-skills
# HEIC round trip: version checks pass even when a codec plugin is missing
RUN cd /tmp && exiftool -ver && heif-info --version && heif-enc --version && test -x /usr/bin/time \
 && convert -size 64x64 gradient: t.png && heif-enc t.png -o t.heic && heif-convert t.heic out.png && convert t.heic out.jpg \
 && rm -f t.png t.heic out.png out.jpg
ENTRYPOINT ["claude", "--dangerously-skip-permissions"]
CMD []
