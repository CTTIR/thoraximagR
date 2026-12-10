# Rib Fracture Displacement by the CWIS Taxonomy

Displacement category of a rib fracture in the taxonomy of the Chest
Wall Injury Society (Edwards et al. 2020), from the share of cortical
contact between the fragments: undisplaced with at least 90 % contact,
displaced with no contact, offset in between.

## Usage

``` r
cwis_displacement(contact_percent)
```

## Arguments

- contact_percent:

  Numeric. Cortical contact in percent (0-100).

## Value

Ordered factor: `"undisplaced"`, `"offset"`, `"displaced"`.

## References

Edwards JG, Clarke P, Pieracci FM, et al. (2020). Taxonomy of multiple
rib fractures: results of the Chest Wall Injury Society international
consensus survey. *Journal of Trauma and Acute Care Surgery*
88(2):e40-e45.
[doi:10.1097/TA.0000000000002282](https://doi.org/10.1097/TA.0000000000002282)

## Examples

``` r
cwis_displacement(c(100, 90, 50, 0))
#> [1] undisplaced undisplaced offset      displaced  
#> Levels: undisplaced < offset < displaced
```
