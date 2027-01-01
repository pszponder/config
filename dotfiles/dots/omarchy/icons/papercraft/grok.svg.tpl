<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="512" height="512" viewBox="0 0 512 512">
  <title>Grok</title>
  <defs>
    <linearGradient id="main" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
    <path id="mark" d="M18.2 4.2A10.4 10.4 0 0 0 3.5 18.5L6 16A6.9 6.9 0 0 1 15.8 6.6ZM22.5 1 8 13.6V18L22.5 5.2ZM21.2 9.5 18.4 12A6.8 6.8 0 0 1 8 18.6L5.5 21.1A10.3 10.3 0 0 0 21.2 9.5Z"/>
  </defs>
  <g transform="translate(56 56) scale(16.67)">
    <use xlink:href="#mark" fill="{{ icon_shadow }}" transform="translate(0 .6)"/>
    <use xlink:href="#mark" fill="url(#main)"/>
  </g>
</svg>
