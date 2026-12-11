# Draw a Shaded Static View of Surface Meshes

Orthographic projection of the same world-coordinate mesh used by
[`view_thorax()`](https://cttir.github.io/thoraximagR/reference/view_thorax.md),
drawn with ggplot2 (no 3D device needed), so it works in reports, on
CRAN and in the README. A `context` mesh (for instance the lungs or the
bony thorax) is drawn translucently behind the main mesh. Camera angles
change only the display: azimuth 0 looks from the patient's right, 90
from the front (anterior), 180 from the left.

## Usage

``` r
plot_injury_3d(
  mesh,
  context = NULL,
  azimuth = 35,
  elevation = 25,
  opacity = 0.95,
  context_alpha = 0.08,
  title = "Injury surfaces",
  legend = TRUE
)
```

## Arguments

- mesh:

  A `thx_mesh` from
  [`injury_mesh()`](https://cttir.github.io/thoraximagR/reference/injury_mesh.md).

- context:

  Optional context `thx_mesh`, drawn translucently.

- azimuth, elevation:

  Camera angles in degrees; elevation must lie between -89 and 89.

- opacity:

  Opacity of the main faces, from zero to one.

- context_alpha:

  Opacity of context faces, from zero to one.

- title:

  Plot title.

- legend:

  Logical. Show one legend entry per class with its volume. Default
  `TRUE`; turn off for maps with many classes.

## Value

A ggplot object, usable with
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html).

## Examples

``` r
mesh <- injury_mesh(thx_example("chest_trauma", "mask"))
lungs <- injury_mesh(thx_example("chest_trauma", "lungs"),
                     labels = thx_labels("lungs"))
plot_injury_3d(mesh, context = lungs, azimuth = 70)
```
