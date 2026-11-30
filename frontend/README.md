# Fierabras CMMS web application

Web application of Fierabras CMMS, developed with React and TypeScript. To install the whole system, use Docker Compose:
see [Install and run](../README.MD#install-and-run).

## Run it for development

You need Node.js 22 and the API running ([api/README](../api/README.md)).

1. Install the dependencies:
   ```bash
   npm ci
   ```
2. Create the configuration file and set `API_URL=http://localhost:8080` in it:
   ```bash
   cp .env.example .env
   ```
   Git ignores `.env`. `npm start` requires it: the values are written to `public/runtime-env.js`.
3. Start:
   ```bash
   npm start
   ```
   The application opens on `http://localhost:3000`, which must be the `PUBLIC_FRONT_URL` of the API.

`npm run build` builds it for production and `npm run lint` checks the code.

## Other documents

[Purpose.pdf](Purpose.pdf) is inherited and describes the original project.

## Contributing

Questions and bug reports: [issue tracker](https://github.com/fierabras/fierabras-cmms/issues). To change the code, see
[CONTRIBUTING](CONTRIBUTING.md).
