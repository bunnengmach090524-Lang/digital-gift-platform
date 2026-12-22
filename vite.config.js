import vue from '@vitejs/plugin-vue'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [vue()],
  resolve: {
    alias: {
      // ESM-safe alternative to __dirname (package.json has "type": "module")
      '@': `${import.meta.dirname}/src`,
    },
  },
})
