FROM node:22-alpine AS base
WORKDIR /app

COPY backend/package.json backend/package-lock.json* ./backend/
WORKDIR /app/backend
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

COPY backend ./
RUN npx prisma generate
RUN npm run build

EXPOSE 4000
CMD ["npm", "run", "start"]

