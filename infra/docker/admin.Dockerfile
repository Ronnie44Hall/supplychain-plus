FROM node:22-alpine AS base
WORKDIR /app

COPY admin/package.json admin/package-lock.json* ./admin/
WORKDIR /app/admin
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

COPY admin ./
RUN npm run build

EXPOSE 3000
CMD ["npm", "run", "start"]

