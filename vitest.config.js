import { defineConfig } from 'vitest/config';

// Vitest runs only the unit tests. Playwright owns e2e/.
export default defineConfig({
  test: {
    include: ['unit/**/*.test.js']
  }
});
