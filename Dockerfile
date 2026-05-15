# ── Stage 1: build the frontend with DISABLE_REGISTRATION=false ──────────────
#
# We clone the exact tag that matches the official image so that all
# dependency versions are identical, then rebuild only the Next.js frontend.
# The resulting .next build artefacts are copied into the official image in
# stage 2, leaving every other binary (backend, workers, cron, etc.) and the
# original entrypoint completely untouched.

FROM node:22-alpine AS frontend-builder

WORKDIR /app

RUN apk add --no-cache git python3 make g++

# Clone the exact release used by the official image
RUN git clone --depth 1 --branch v2.21.7 \
      https://github.com/gitroomhq/postiz-app.git .

# Install pnpm at the version pinned in the repo
RUN npm install -g pnpm@10.6.1

# Install all workspace dependencies
RUN pnpm install --frozen-lockfile

# Build the frontend with registration enabled.
# NEXT_PUBLIC_* vars are baked into the JS bundle at build time, so we must
# set DISABLE_REGISTRATION here rather than at runtime.
ENV DISABLE_REGISTRATION=false
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

# Build only the frontend package (much faster than building the whole repo)
RUN pnpm --filter @postiz/frontend build

# ── Stage 2: patch the official image ────────────────────────────────────────
#
# Start from the official release image so we inherit the correct backend /
# workers binaries, node_modules, scripts, and the original ENTRYPOINT/CMD.

FROM ghcr.io/gitroomhq/postiz-app:v2.21.7

# Overwrite the frontend build output with our registration-enabled version.
# The official image stores the Next.js output at /app/apps/frontend/.next
COPY --from=frontend-builder /app/apps/frontend/.next /app/apps/frontend/.next

# The official image's entrypoint and CMD are preserved automatically.