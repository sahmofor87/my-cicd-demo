FROM node:24-alpine

# Install Alpine security fixes released after the base image was built
RUN apk upgrade --no-cache

WORKDIR /app

# The app has no npm dependencies, so only its own files are needed
COPY package.json app.js ./

# npm is not used at runtime; removing it reduces the attack surface
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx

USER node

EXPOSE 3000

CMD ["node", "app.js"]
