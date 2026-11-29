FROM node:20-alpine

ENV NODE_ENV=production
WORKDIR /app

COPY package.json index.js ./

USER node
CMD ["node", "index.js"]
