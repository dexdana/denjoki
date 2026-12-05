
/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,jsx,ts,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        ink: "#090b16",
        panel: "#111629",
        brand: {
          DEFAULT: "#8b5cf6",
          light: "#a78bfa",
          dark: "#6d28d9",
        },
        accent: {
          DEFAULT: "#22d3ee",
          light: "#67e8f9",
        },
      },
    },
  },
  plugins: [],
};
