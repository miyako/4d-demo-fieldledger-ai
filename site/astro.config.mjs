import { defineConfig } from 'astro/config';

export default defineConfig({
  site: 'https://miyako.github.io',
  base: '/4d-demo-fieldledger-ai/',
  output: 'static',
  trailingSlash: 'always',
  build: {
    assets: '_astro',
  },
});
