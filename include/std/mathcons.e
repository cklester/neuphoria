--****
-- # Mathematical constants
--
-- Numbers that calculations often need. `std/math.e` includes them too.
--
-- ```
-- include std/mathcons.e
--
-- ? 2 * PI * 10                        -- 62.831853
-- ? sin(30 * DEGREES_TO_RADIANS)       -- 0.5
-- ```
namespace mathcons

constant M_INFINITY = 102

--****
-- ## Constants

public constant
	--** how far it is around a circle that is 1 across
	PI        = 3.14159_26535_89793_23846,
	--** `PI / 4`
	QUARTPI   = 0.78539_81633_97448_30962,
	--** `PI / 2`
	HALFPI    = 1.57079_63267_94896_61923,
	--** `PI * 2`, a full turn
	TWOPI     = 6.28318_53071_79586_47692,
	--** `PI * PI`
	PISQR     = 9.86960_44010_89358_61883,
	--** `1 / sqrt(2 * PI)`
	INVSQ2PI  = 0.39894_22804_01433_67794,
	--** `(1 + sqrt(5)) / 2`, the golden ratio
	PHI       = 1.61803_39887_49894_84820,
	--** the base of the natural logarithm, [`log`]
	E            = 2.71828_18284_59045_23536,
	--** `log(2)`
	LN2       = 0.69314_71805_59945_30941,
	--** `1 / log(2)`
	INVLN2    = 1.44269_50408_88963_40736,
	--** `log(10)`
	LN10      = 2.30258_50929_94045_68401,
	--** `1 / log(10)`
	INVLN10   = 0.43429_44819_03251_82765,
	--** `sqrt(2)`
	SQRT2     = 1.41421_35623_73095_04880,
	--** `sqrt(2) / 2`
	HALFSQRT2 = 0.70710_67811_86547_52440,
	--** `sqrt(3)`
	SQRT3     = 1.73205_08075_68877_29353,
	--** `PI / 180`: degrees times this are radians
	DEGREES_TO_RADIANS  = 0.01745_32925_19943_29576,
	--** `180 / PI`: radians times this are degrees
	RADIANS_TO_DEGREES   = 57.29577_95130_82320_90712,
	--** Euler's constant, gamma
	EULER_GAMMA  = 0.57721_56649_01532_86061,
	--** `sqrt(E)`
	SQRTE        = 1.64872_12707_00128_14684,
	$
	
public constant
		--** infinity: larger than any other number
		PINF     = machine_func( M_INFINITY, {})

public constant
		--** infinity below 0: smaller than any other number
		MINF     = - PINF,
		--** `sqrt(5)`
		SQRT5 = 2.23606_79774_99789_69641

