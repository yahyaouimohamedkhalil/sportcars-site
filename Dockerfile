FROM node:20-alpine

ENV NODE_ENV=production
WORKDIR /app

# Install only production dependencies, exactly as locked
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Copy the app and give the files to the non-root user
COPY --chown=node:node . .

USER node

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
  CMD wget -qO- http://localhost:3000/health || exit 1

CMD ["node", "server.js"]
