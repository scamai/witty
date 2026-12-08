# Witty Clover themes

Clover Light uses warm paper and forest ink. Clover Dark uses a deep green background and softer highlights. Both include all 16 ANSI colors, a block cursor color pair and selection colors. The themes load in Witty v0.3.0 and Ghostty.

## Install

From the repository root, copy the [Light](Witty%20Clover%20Light) and [Dark](Witty%20Clover%20Dark) files into Witty’s theme directory.

```sh
witty_theme_dir="$HOME/.config/witty/themes"
mkdir -p "$witty_theme_dir"
cp 'docs/themes/Witty Clover Light' 'docs/themes/Witty Clover Dark' "$witty_theme_dir/"
```

When Witty runs with a custom `XDG_CONFIG_HOME`, use `$XDG_CONFIG_HOME/witty/themes` from the app’s environment. An export in `.zshrc` applies to the interactive shell. A Finder launch uses the macOS app environment.

Open your [Witty configuration](../witty-install.md#first-launch-and-your-ghostty-config) with **⌘,**. Set `theme` to follow macOS Appearance.

```ini
theme = light:Witty Clover Light,dark:Witty Clover Dark
```

Use `theme = Witty Clover Light` or `theme = Witty Clover Dark` to keep one appearance. Press **⌘⇧,** to reload. Restore your previous `theme` line to switch back. Explicit color settings in your configuration take precedence over theme colors.

For Ghostty on macOS or Linux, copy the same files into `~/.config/ghostty/themes/`. With a custom `XDG_CONFIG_HOME`, use `$XDG_CONFIG_HOME/ghostty/themes` from the Ghostty process. Use the same `theme` setting. [Ghostty theme documentation](https://ghostty.org/docs/features/theme)

## Palette previews

Both previews use example shell output and a synthetic git diff. They include the ANSI colors in index order, a selection and the block cursor.

![Clover Light palette preview with a shell prompt, red and green diff lines, selection, cursor and all 16 ANSI colors.](clover-light.png)

![Clover Dark palette preview with a shell prompt, red and green diff lines, selection, cursor and all 16 ANSI colors.](clover-dark.png)

## Contrast

Ratios are measured on the themes’ solid sRGB backgrounds.

| Pair | Light | Dark |
| --- | ---: | ---: |
| Default text / background | 11.27:1 | 14.14:1 |
| Lowest ANSI foreground / background | 4.70:1 | 5.07:1 |
| Block cursor / background | 6.64:1 | 11.68:1 |
| Text in block cursor / cursor | 6.64:1 | 11.68:1 |
| Selection fill / background | 4.86:1 | 3.17:1 |
| Selected text / selection fill | 5.16:1 | 4.92:1 |

From the repository root, run `swift docs/themes/render-previews.swift` to regenerate the previews and check the theme files. Add `--check` to verify the colors without rewriting the images.
