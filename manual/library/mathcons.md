<!-- Made from include/std/mathcons.e by source/make_library.neu: change the comments there -->
# Mathematical constants

```euphoria
include std/mathcons.e
```

Its namespace is `mathcons`.

Numbers that calculations often need. `std/math.e` includes them too.

```euphoria
include std/mathcons.e

? 2 * PI * 10                        -- 62.831853
? sin(30 * DEGREES_TO_RADIANS)       -- 0.5
```

## Constants

| Name | Meaning |
| --- | --- |
| `PI` | how far it is around a circle that is 1 across |
| `QUARTPI` | `PI / 4` |
| `HALFPI` | `PI / 2` |
| `TWOPI` | `PI * 2`, a full turn |
| `PISQR` | `PI * PI` |
| `INVSQ2PI` | `1 / sqrt(2 * PI)` |
| `PHI` | `(1 + sqrt(5)) / 2`, the golden ratio |
| `E` | the base of the natural logarithm, [`log`] |
| `LN2` | `log(2)` |
| `INVLN2` | `1 / log(2)` |
| `LN10` | `log(10)` |
| `INVLN10` | `1 / log(10)` |
| `SQRT2` | `sqrt(2)` |
| `HALFSQRT2` | `sqrt(2) / 2` |
| `SQRT3` | `sqrt(3)` |
| `DEGREES_TO_RADIANS` | `PI / 180`: degrees times this are radians |
| `RADIANS_TO_DEGREES` | `180 / PI`: radians times this are degrees |
| `EULER_GAMMA` | Euler's constant, gamma |
| `SQRTE` | `sqrt(E)` |

| Name | Meaning |
| --- | --- |
| `PINF` | infinity: larger than any other number |

| Name | Meaning |
| --- | --- |
| `MINF` | infinity below 0: smaller than any other number |
| `SQRT5` | `sqrt(5)` |

[`log`]: math.md#log
