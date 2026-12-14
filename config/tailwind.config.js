const defaultTheme = require('tailwindcss/defaultTheme')

module.exports = {
  daisyui: {
    themes: ["light", "dark", "cupcake", "corporate", "fantasy"],
  },
  tailwindcss: {
    themes: ["defaultTheme"]
  },
  content: [
    './public/*.html',
    './app/helpers/**/*.rb',
    './app/javascript/**/*.js',
    './app/views/**/*.{erb,haml,html,slim}'
  ],
  theme: {
    extend: {
      fontFamily: {
        sans: ['Inter var', ...defaultTheme.fontFamily.sans],
      },
    },
  },
  plugins: [
    require('tailwindcss/defaultTheme'),
    require('@tailwindcss/forms'),
    require('@tailwindcss/aspect-ratio'),
    require('@tailwindcss/typography'),
    require('@tailwindcss/container-queries'),
  ]
}
