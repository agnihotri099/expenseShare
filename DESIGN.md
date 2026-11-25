# Anuyog Software Solutions --- Design System

> Visual reference: the supplied Anuyog logo image (1280 × 720 px, PNG
> with transparency).
>
> This document records the visual language visible in that asset and
> translates it into practical guidance for digital products,
> presentations, and marketing material. Exact font names and official
> brand color specifications are not embedded in the image; color values
> below are sampled or close visual matches and should be treated as
> working specifications until confirmed against official brand files.

## 1. Brand character

**Brand name:** Anuyog\
**Descriptor:** Anuyog Software Solutions Private Limited\
**Visual personality:** modern, technology-led, confident, clean, and
approachable.

The identity is built around a large geometric, ribbon-like capital
**A**. Its overlapping curved and angular sections create a sense of
motion, connection, and forward progress. The wordmark is bold,
uppercase, and highly legible. The descriptor sits beneath it in white,
using a smaller but still heavy weight.

### Core visual principles

-   Use blue as the primary brand signal.
-   Use cyan as an energetic highlight and transition color.
-   Keep layouts uncluttered, with strong alignment and generous
    negative space.
-   Prefer simple geometric shapes and restrained gradients over
    decorative effects.
-   Use bold, clear typography for headings and concise supporting copy.
-   Preserve the logo proportions and the separation between symbol,
    wordmark, and descriptor.

## 2. Color palette

The supplied image has a transparent background. The black visible in
some image viewers is the transparency preview, not a brand background
color. The logo itself contains blue, cyan, and pale blue lettering,
plus a white descriptor.

### Primary sampled colors

  -------------------------------------------------------------------------
  Token                            Hex                  RGB Recommended
                                                            role
  --------------- -------------------- -------------------- ---------------
  Anuyog Light               `#96C4E9`        150, 196, 233 Main wordmark
  Blue                                                      color;
                                                            prominent
                                                            headings and
                                                            brand accents

  Anuyog Cyan                `#36C5F3`         54, 197, 243 Bright
                                                            highlight;
                                                            active states
                                                            and gradient
                                                            endpoint

  Anuyog Deep                `#3266B2`         50, 102, 178 Structural
  Blue                                                      blue; buttons,
                                                            links, and
                                                            strong accents

  Anuyog Royal               `#3158A8`          49, 88, 168 Darker blue
  Blue                                                      detail;
                                                            emphasis and
                                                            gradient depth

  White                      `#FFFFFF`        255, 255, 255 Descriptor text
                                                            and use on dark
                                                            brand surfaces
  -------------------------------------------------------------------------

These values are representative samples from the supplied raster logo.
Anti-aliasing and gradient transitions create many nearby pixel colors,
so do not interpret every sampled intermediate pixel as a separate brand
swatch.

### Supporting UI colors

The logo does not define a complete interface palette. The following
neutral colors are suggested companions, not sampled official brand
colors:

  Token            Hex Recommended role
  -------- ----------- --------------------------------------------
  Ink        `#142235` Primary text on light backgrounds
  Slate      `#526477` Secondary text
  Mist       `#F3F7FB` Subtle page and section backgrounds
  Border     `#DCE6EF` Dividers, input borders, and card outlines
  White      `#FFFFFF` Main light surface
  Night      `#101820` Dark UI background

### Color balance

A practical starting balance for interfaces and collateral:

-   **60%** white or very light neutral surfaces
-   **25%** blue family
-   **10%** cyan highlights
-   **5%** dark text and supporting neutral accents

This is a layout guideline, not a measured property of the logo. Avoid
using cyan for large blocks of small text; it is best as an accent.

## 3. Gradients

The symbol uses blended blues rather than a single flat fill. It
includes a vivid cyan/blue curved foreground ribbon and darker blue
areas that give the mark depth.

Suggested CSS gradients that approximate the visual treatment:

``` css
:root {
  --anuyog-light-blue: #96C4E9;
  --anuyog-cyan: #36C5F3;
  --anuyog-deep-blue: #3266B2;
  --anuyog-royal-blue: #3158A8;
}

.brand-gradient {
  background: linear-gradient(135deg, #36C5F3 0%, #438BCB 48%, #3158A8 100%);
}

.brand-gradient-soft {
  background: linear-gradient(110deg, #36C5F3 0%, #96C4E9 100%);
}

.brand-gradient-deep {
  background: linear-gradient(145deg, #438BCB 0%, #3158A8 100%);
}
```

Use gradients selectively: primary brand panels, hero accents,
illustration details, and selected buttons. Avoid applying a gradient to
every card or every heading.

## 4. Logo construction and usage

### Visible composition

The supplied logo is a wide horizontal lockup:

1.  A large stylized capital **A** symbol on the left.
2.  The uppercase wordmark **ANUYOG** on the right, in pale blue.
3.  The descriptor **Anuyog Software Solutions Private Limited** below
    the wordmark, in white.

The icon and wordmark form one visual unit. The descriptor is aligned to
the overall lockup and should remain readable.

### Clear space

As a practical minimum, leave clear space around the logo equal to the
height of the wordmark's capital letter. Increase this space where
possible, especially in headers and cover pages.

### Minimum size

The source image does not specify an official minimum size. As a working
guideline:

-   Full lockup: avoid rendering below approximately **280 px wide** in
    digital layouts.
-   Symbol-only use: keep enough size to preserve the inner ribbon shape
    and avoid visual merging.
-   For print, test the actual output size before production.

### Backgrounds

Preferred backgrounds:

-   Transparent over white or very light neutral surfaces, where the
    pale-blue wordmark remains visible.
-   Dark navy or near-black surfaces, where the white descriptor and
    pale-blue wordmark have strong contrast.

Use the supplied transparent PNG on a dark background if reproducing the
exact appearance shown in the reference. On a white background, the
white descriptor will disappear; use an approved alternate logo lockup
or a dark descriptor rather than editing the master asset ad hoc.

### Do

-   Keep the logo's original aspect ratio.
-   Use the original transparent asset whenever possible.
-   Keep the symbol and wordmark together for primary brand
    identification.
-   Use the symbol alone only when space is constrained and the brand is
    already established.
-   Preserve the original colors and gradient transitions.

### Don't

-   Stretch, skew, rotate, or crop the logo.
-   Recolor the logo with unapproved colors.
-   Add outlines, shadows, glows, or bevel effects.
-   Place the logo over a busy image or a background that reduces
    contrast.
-   Recreate the wordmark using an arbitrary font when the original
    artwork is available.
-   Put the transparent white descriptor on a white background.

## 5. Typography

The supplied image does not contain font metadata, so the exact typeface
cannot be identified reliably from the raster. The wordmark appears as a
heavy, geometric sans-serif in uppercase. The descriptor is also bold,
with rounded, friendly forms.

### Recommended type direction

Choose a modern sans-serif family with:

-   Geometric or neo-grotesque construction
-   Clear uppercase forms
-   Strong bold and semibold weights
-   Good legibility at small sizes
-   Broad Latin character coverage

Possible implementation choices (suggestions, not confirmed brand
fonts): **Inter**, **Manrope**, or **Montserrat**. Select one family and
use it consistently rather than mixing several.

### Suggested type scale

  Style       Suggested size     Weight Usage
  --------- ---------------- ---------- ----------------------------------
  Display          48--64 px   700--800 Landing-page hero or cover title
  H1               36--44 px        700 Main page heading
  H2               28--32 px   650--700 Major section heading
  H3               20--24 px   600--700 Card and subsection headings
  Body             16--18 px   400--500 Paragraphs and descriptions
  Small            13--14 px   400--500 Labels, metadata, captions

Use comfortable line-height: approximately 1.1--1.2 for large headings
and 1.45--1.65 for body copy.

## 6. Layout, shapes, and imagery

### Layout

-   Use a clear grid and consistent left alignment.
-   Prefer generous spacing over dense content.
-   Keep important content in a readable central column.
-   Use blue accents to guide attention rather than filling every
    surface.
-   Use consistent spacing increments (for example, 4, 8, 12, 16, 24,
    32, and 48 px).

### Shapes

The logo combines straight diagonal edges with a sweeping curved ribbon.
Supporting graphics can echo this language through:

-   Angled panels and diagonal cuts
-   Smooth arcs or ribbon-like curves
-   Layered blue shapes
-   Subtle geometric patterns

Keep these elements abstract and restrained. Do not imitate the logo so
closely that supporting graphics compete with it.

### Imagery

Use crisp, contemporary technology and workplace imagery. Favor natural
lighting, clean compositions, and blue-toned accents where appropriate.
Avoid generic stock imagery with excessive neon effects or overly
saturated blue filters.

## 7. UI component guidance

### Buttons

-   Primary: deep or royal blue fill with white text.
-   Secondary: white or light surface with a deep-blue border and text.
-   Accent: cyan for small, high-visibility actions; verify text
    contrast before use.
-   Use clear hover, focus, disabled, and pressed states.

### Cards and panels

-   White surface on a light neutral page.
-   Thin, cool-gray border.
-   Modest corner radius (8--14 px).
-   Minimal or no shadow.
-   Use a blue top border, icon, or small accent rather than a full
    saturated fill.

### Links and focus states

-   Use deep blue for links on light backgrounds.
-   Underline links where their role may not otherwise be obvious.
-   Provide a visible keyboard focus indicator. A 2--3 px blue/cyan
    outline with sufficient offset is a reasonable starting point.

## 8. Accessibility and contrast

The light-blue wordmark color `#96C4E9` is a brand display color, but it
may not provide sufficient contrast for small text on white. Do not use
it for ordinary body copy on a white background.

-   Use dark ink or deep blue for small text on light surfaces.
-   Use white text on sufficiently dark blue surfaces.
-   Do not rely on color alone to communicate status or meaning.
-   Check text and interactive controls against WCAG contrast
    requirements in the final UI.
-   Test the logo on every intended background, especially because the
    descriptor is white.

## 9. Suggested design tokens

``` css
:root {
  /* Brand */
  --color-brand-light: #96C4E9;
  --color-brand-cyan: #36C5F3;
  --color-brand-blue: #3266B2;
  --color-brand-deep: #3158A8;

  /* Neutrals — proposed UI companions */
  --color-text: #142235;
  --color-text-muted: #526477;
  --color-surface: #FFFFFF;
  --color-surface-soft: #F3F7FB;
  --color-border: #DCE6EF;
  --color-dark: #101820;

  /* Typography */
  --font-family: "Inter", "Manrope", Arial, sans-serif;

  /* Shape and spacing */
  --radius-card: 12px;
  --radius-button: 8px;
  --space-1: 4px;
  --space-2: 8px;
  --space-3: 12px;
  --space-4: 16px;
  --space-6: 24px;
  --space-8: 32px;
  --space-12: 48px;
}
```

## 10. Asset notes and limitations

-   Reference asset dimensions: **1280 × 720 px**.
-   File format: **PNG with alpha transparency**.
-   The background pixels are transparent; black shown by some viewers
    is a transparency preview.
-   The visible logo colors include pale blue, cyan, multiple blue
    gradient tones, and white.
-   The logo image does not provide official Pantone, CMYK, or
    print-production values.
-   The image does not identify the original font family.
-   No alternate light-background or monochrome logo versions were
    supplied.

For production branding, request the original vector artwork (SVG, EPS,
or PDF), official color specifications, and approved light/dark logo
variants from the brand owner. Those assets should take precedence over
the approximations in this guide.

## 11. Quick reference

-   **Primary wordmark:** `#96C4E9`
-   **Bright accent:** `#36C5F3`
-   **Deep brand blue:** `#3266B2`
-   **Darker blue detail:** `#3158A8`
-   **Descriptor:** `#FFFFFF`
-   **Suggested UI font:** Inter or Manrope (unconfirmed)
-   **Overall look:** clean, modern, blue-led, geometric, spacious
-   **Logo background:** transparent PNG; use a dark surface when
    retaining the white descriptor
