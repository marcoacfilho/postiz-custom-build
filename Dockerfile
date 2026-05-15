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

# Create PM2 ecosystem config to start all three Postiz services
RUN cat > /app/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [
    {
      name: 'backend',
      script: 'node',
      args: 'dist/apps/backend/main.js',
      cwd: '/app',
      env: {
        NODE_ENV: 'production',
        PORT: '3000',
      },
    },
    {
      name: 'workers',
      script: 'node',
      args: 'dist/apps/workers/main.js',
      cwd: '/app',
      env: {
        NODE_ENV: 'production',
        PORT: '3001',
      },
    },
    {
      name: 'frontend',
      script: 'node',
      args: 'apps/frontend/server.js',
      cwd: '/app',
      env: {
        NODE_ENV: 'production',
        PORT: '4200',
        HOSTNAME: '0.0.0.0',
      },
    },
  ],
};
EOF

EXPOSE 4200 3000 3001

CMD ["pm2-runtime", "start", "ecosystem.config.js"]