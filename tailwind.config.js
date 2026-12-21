/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    './index.html',
    './src/**/*.{vue,js,jsx,ts,tsx}',
  ],
  theme: {
    extend: {
      colors: {
        beige: '#f0e8e0',
        cream: '#f5f0e1',
        'soft-white': '#ffffff',
        'gentle-pink': '#f8c8c8',
        'pink-accent': '#ff6b6b',
      },
      fontFamily: {
        sans: ['"Inter"', 'sans-serif'],
        serif: ['"Merriweather"', 'serif'],
      },
    },
  },
  plugins: [],
}