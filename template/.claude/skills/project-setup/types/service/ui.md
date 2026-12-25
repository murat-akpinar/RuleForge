---
paths:
  - "**/*.{tsx,jsx,vue,svelte,astro,html,css,scss}"
---

# User interface

If the project has its own design rules or component library, those win.

## Content
- Show only text the user needs in order to act, each fact once per page. No slogans, no sublabel that repeats the label.
- One term per concept on every screen, in the user's words; internal names don't leak into the UI.
- A button names its action ("Create project", not "Submit").

## Look
- One filled primary button and one dominant element per view.
- Colour carries meaning (error, warning, selected); hierarchy comes from size, weight and spacing. No decorative gradients, glows, sparkle icons or coloured left borders.
- A badge marks an exception, never the default case. Borders are few and never nested.
- Reuse the existing component. A change to one applies to its sibling pages too.

## Behaviour
- No layout shift: the loading placeholder has the shape of the rows it stands for, and hover, selected and field error styles move nothing. Once loaded, a container is as tall as its content: no fixed height that leaves a filtered or failed list mostly blank.
- Loading, empty and failed are three different states. The empty one never flashes while loading, and says what to do next.
- Modals are never nested.
- Tabs, filters and pagination live in the URL, so a view survives a refresh and can be shared. Personal data and tokens don't go there.

## Accessibility
- Everything clickable is a real `button` or `a`, reachable and usable by keyboard with a visible focus.
- Every input has a `label` (a placeholder is not one); an icon-only button has an accessible name; an error is tied to its field.
- Text contrast is at least 4.5:1, and colour is never the only signal.
