/* Dotfiles theme for Obsidian, from Omarchy (MIT, see ../LICENSE-omarchy) */

.theme-dark, .theme-light {
  /* Core colors */
  --background-primary: {{ background }};
  --background-primary-alt: {{ background }};
  --background-secondary: {{ background }};
  --background-secondary-alt: {{ background }};
  --text-normal: {{ foreground }};
  --bold-color: {{ obsidian_bold }};
  --italic-color: {{ green }};

  /* Selection colors */
  --text-selection: {{ selection_background }};

  /* Border color */
  --background-modifier-border: {{ muted }};

  /* Semantic heading colors */
  --h1-color: {{ red }};
  --h2-color: {{ orange }};
  --h3-color: {{ yellow }};
  --h4-color: {{ green }};
  --h5-color: {{ obsidian_bold }};
  --h6-color: {{ accent }};

  /* Lists and indentation guides */
  --list-spacing: 0.1em;
  --list-marker-color: {{ obsidian_bold }};
  --list-marker-color-hover: var(--text-muted);
  --list-marker-color-collapsed: {{ accent }};
  --indentation-guide-color: color-mix(in srgb, {{ muted }} 45%, {{ background }});
  --indentation-guide-color-active: color-mix(in srgb, var(--list-marker-color) 70%, transparent);
  --indentation-guide-width: 2px;
  --indentation-guide-width-active: var(--indentation-guide-width);

  /* Links and accents */
  --text-link: {{ blue }};
  --text-accent: {{ accent }};
  --text-accent-hover: {{ accent }};
  --interactive-accent: {{ accent }};
  --interactive-accent-hover: {{ accent }};

  /* Muted text */
  --text-muted: color-mix(in srgb, {{ foreground }} 70%, transparent);
  --text-faint: color-mix(in srgb, {{ foreground }} 55%, transparent);

  /* Code */
  --code-background: {{ dark_background }};
  --code-normal: {{ cyan }};

  /* Errors and success */
  --text-error: {{ red }};
  --text-error-hover: {{ red }};
  --text-success: {{ green }};

  /* Tags */
  --tag-color: {{ cyan }};
  --tag-background: {{ muted }};

  /* Graph */
  --graph-line: {{ muted }};
  --graph-node: {{ accent }};
  --graph-node-focused: {{ blue }};
  --graph-node-tag: {{ cyan }};
  --graph-node-attachment: {{ green }};
}

/* Use the palette in the editor even with the old colored-headings snippet enabled. */
.markdown-source-view .cm-header-1 { color: var(--h1-color); }
.markdown-source-view .cm-header-2 { color: var(--h2-color); }
.markdown-source-view .cm-header-3 { color: var(--h3-color); }
.markdown-source-view .cm-header-4 { color: var(--h4-color); }
.markdown-source-view .cm-header-5 { color: var(--h5-color); }
.markdown-source-view .cm-header-6 { color: var(--h6-color); }

.nav-folder-title-content {
  font-weight: var(--font-bold);
}

/* Tasks in Live Preview and Reading view */
:is(.markdown-source-view, .markdown-rendered) {
  --checkbox-color: {{ green }};
  --checkbox-color-hover: {{ green }};
  --checklist-done-color: {{ green }};
}

:is(.markdown-source-view, .markdown-rendered) [data-task="-"] {
  --task-icon-color: var(--text-muted);
  --task-icon-shape: inset(44% 18% round 1px);
}

:is(.markdown-source-view, .markdown-rendered) [data-task="*"] {
  --task-icon-color: {{ yellow }};
  --task-icon-shape: polygon(50% 6%, 63% 35%, 96% 38%, 72% 60%, 79% 94%, 50% 77%, 21% 94%, 28% 60%, 4% 38%, 37% 35%);
}

:is(.markdown-source-view, .markdown-rendered) :is(
  input.task-list-item-checkbox:is([data-task="-"], [data-task="*"]),
  :is([data-task="-"], [data-task="*"]) > input.task-list-item-checkbox,
  :is([data-task="-"], [data-task="*"]) > p > input.task-list-item-checkbox
):checked {
  --checkbox-marker-color: var(--task-icon-color);
  background-color: transparent;
  border-color: transparent;

  &::after {
    mask-image: none;
    clip-path: var(--task-icon-shape);
  }
}

body:not(.tasks) :is(.HyperMD-task-line, .task-list-item)[data-task="-"] {
  color: var(--text-muted);
  text-decoration: line-through;
}

/* Code blocks */
.markdown-rendered code {
  color: {{ cyan }};
}

/* Syntax highlighting */
.cm-s-obsidian span.cm-keyword { color: {{ red }}; }
.cm-s-obsidian span.cm-string { color: {{ green }}; }
.cm-s-obsidian span.cm-number { color: {{ yellow }}; }
.cm-s-obsidian span.cm-comment { color: {{ secondary_foreground or muted }}; }
.cm-s-obsidian span.cm-operator { color: {{ blue }}; }
.cm-s-obsidian span.cm-def { color: {{ blue }}; }

/* Links */
.markdown-rendered a {
  color: var(--text-link);
}

/* Blockquotes */
.markdown-rendered blockquote {
  border-left-color: {{ accent }};
}

/* Active elements */
.workspace-leaf.mod-active .workspace-leaf-header-title {
  color: var(--interactive-accent);
}

.nav-file-title.is-active {
  color: var(--interactive-accent);
}

/* Search results */
.search-result-file-title {
  color: var(--interactive-accent);
}
