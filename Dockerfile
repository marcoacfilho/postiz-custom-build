FROM node:22-alpine AS builder

WORKDIR /app

# Clone the Postiz repo
RUN apk add --no-cache git && \
  git clone https://github.com/gitroomhq/postiz-app.git . && \
  git checkout main

# Install pnpm
RUN npm install -g pnpm@10.6.1

# Install dependencies
RUN pnpm install --frozen-lockfile

# Build with registration enabled
ENV DISABLE_REGISTRATION=false
ENV NODE_ENV=production

RUN pnpm run build

# Runtime stage
FROM node:22-alpine

WORKDIR /app

COPY --from=builder /app /app

RUN npm install -g pnpm pm2

EXPOSE 4200 3000 3001

CMD ["pm2-runtime", "start", "ecosystem.config.js"]