# Chrome uses %s for the query. Firefox replaces it with {searchTerms}.
[
  {
    name = "GitHub";
    shortcut = "gh";
    url = "https://github.com/search?q=%s";
  }
  {
    name = "Nix Packages";
    shortcut = "np";
    url = "https://search.nixos.org/packages?query=%s";
  }
  {
    name = "NixOS Options";
    shortcut = "no";
    url = "https://search.nixos.org/options?query=%s";
  }
  {
    name = "YouTube Search";
    shortcut = "yt";
    url = "https://www.youtube.com/results?search_query=%s";
  }
  {
    # Keep this distinct from Firefox's built-in DuckDuckGo engine.
    name = "DuckDuckGo Search";
    shortcut = "ddg";
    url = "https://duckduckgo.com/?q=%s";
  }
  {
    name = "Amazon US";
    shortcut = "amazon";
    url = "https://www.amazon.com/s?k=%s";
  }
  {
    name = "eBay US";
    shortcut = "ebay";
    url = "https://www.ebay.com/sch/i.html?_nkw=%s";
  }
  {
    name = "YouTube Music";
    shortcut = "ytm";
    url = "https://music.youtube.com/search?q=%s";
  }
  {
    name = "MDN Web Docs";
    shortcut = "mdn";
    url = "https://developer.mozilla.org/en-US/search?q=%s";
  }
  {
    name = "Google Web Search";
    shortcut = "g";
    url = "https://www.google.com/search?q=%s";
  }
  {
    name = "ChatGPT";
    shortcut = "gpt";
    url = "https://chatgpt.com/?q=%s";
  }
  {
    name = "Claude";
    shortcut = "claude";
    url = "https://claude.ai/new?q=%s";
  }
]
