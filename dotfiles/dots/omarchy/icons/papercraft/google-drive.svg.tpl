<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>Google Drive</title>
  <defs>
    <linearGradient id="main" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
  </defs>
  <g transform="translate(56 50) scale(16.67)">
    <path fill="{{ icon_shadow }}" fill-rule="evenodd" transform="translate(0 .6)"
          d="M8 2H16L24 16 20 23H4L0 16ZM12 9 8 16H16Z"/>
    <path fill="url(#main)" d="M8 2H16L8 16 4 23 0 16Z"/>
    <path fill="{{ icon_paper }}" d="M8 2H16L24 16H16Z"/>
    <path fill="url(#main)" d="M8 16H24L20 23H4Z"/>
  </g>
</svg>
