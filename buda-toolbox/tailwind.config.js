/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      colors: {
        buda: {
          bg: '#07090e',
          panel: '#0d111a',
          card: '#121826',
          border: '#1e293b',
          gold: '#f59e0b',
          cyan: '#06b6d4',
          emerald: '#10b981',
          crimson: '#ef4444',
        },
      },
    },
  },
  plugins: [],
};
