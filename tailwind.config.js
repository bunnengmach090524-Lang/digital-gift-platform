/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    './index.html',
    './src/**/*.{vue,js,jsx,ts,tsx}',
  ],
  theme: {
    extend: {
      colors: {
        ink: '#2B1B3D',
        paper: '#FBF9FF',
        'paper-warm': '#F5F1FA',
        berry: '#C8356B',
        'berry-dark': '#A62A58',
        marigold: '#F2A93B',
        pine: '#1F6F5C',
        'ink-muted': '#5A4D66',
        'ink-faint': '#7A6F85',
        border: '#E6DFEC',
        'border-strong': '#CFC3D8',
        surface: '#FFFFFF',
        danger: '#B4233A',
      },
      fontFamily: {
        sans: ['"Kantumruy Pro"', '"Noto Sans SC"', 'system-ui', '-apple-system', 'sans-serif'],
        display: ['"Kantumruy Pro"', '"Noto Sans SC"', 'system-ui', 'sans-serif'],
      },
    },
  },
  plugins: [],
}