# syntax=docker.io/docker/dockerfile:1.29.0@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

FROM docker.io/oven/bun:1.4.5@sha256:3aa040e5445efa09d75bb428a64ba50db13e2b3ac9b6b0c7f145615f62b2ee18 AS builder
WORKDIR /src
COPY package.json bun.lock bunfig.toml ./
RUN bun install --frozen-lockfile --production
COPY tsconfig.json ./
COPY app/ app/
COPY scripts/build.ts scripts/build.ts
RUN bun scripts/build.ts

FROM ghcr.io/acidghost/yt-dlp-oci:2026.11.23-0@sha256:50a9ae95a4daa0a8df68d9fb06f3b6c53a8b20fce221168e177410c38d0b1d13
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg \
    && rm -rf /var/lib/apt/lists/*
COPY --from=builder /src/dist/yt-dlp-web /usr/local/bin/yt-dlp-web
ENV HOST=0.0.0.0 PORT=3000 DATA_DIR=/data DENO_DIR=/data/.deno
# PUBLIC_ORIGIN must be set to the ingress HTTPS origin at runtime.
USER ytdlp:ytdlp
WORKDIR /data
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD python3 -c 'import urllib.request; urllib.request.urlopen("http://127.0.0.1:3000/healthz", timeout=3).close()' || exit 1
ENTRYPOINT ["/usr/local/bin/yt-dlp-web"]
