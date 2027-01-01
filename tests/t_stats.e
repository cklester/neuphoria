
include std/unittest.e
include std/stats.e
include std/sort.e

test_equal("small list", {4,1}, small( {4,5,6,1,7,5,4,3,"text"}, 3 ))
test_equal("small 1", {}, small( {100}, 5 ))
test_equal("small text", {}, small( {"text"},ST_IGNSTR ))
test_equal("small empty", {}, small( {},5 ))

test_equal("stdev list", 1.3451854183, stdev( {4,5,6,7,5,4,3,"text"}, ST_IGNSTR ))
test_equal("stdev 1", 0, stdev( {100} ))
test_equal("stdev text", {}, stdev( {"text"}, ST_IGNSTR  ))
test_equal("stdev empty", {}, stdev( {} ))

test_equal("stdev a list", 2.121320344, stdev( {4,5,6,7,5,4,3,"text"}, ST_ZEROSTR ))
test_equal("stdev a 1", 0, stdev( {100}, 0 ))
test_equal("stdev a text", 0, stdev( {"text"}, 0 ))
test_equal("stdev a empty", {}, stdev( {}, 0 ))

test_equal("stdev p list", 1.245399698, stdev( {4,5,6,7,5,4,3,"text"}, ST_IGNSTR, ST_FULLPOP ))
test_equal("stdev p 1", 0, stdev( {100}, ST_IGNSTR, ST_FULLPOP ))
test_equal("stdev p text", {}, stdev( {"text"}, ST_IGNSTR, ST_FULLPOP ))
test_equal("stdev p empty", {}, stdev( {}, ST_IGNSTR, ST_FULLPOP ))


test_equal("stdev pa list", 1.984313483, stdev( {4,5,6,7,5,4,3,"text"}, ST_ZEROSTR, ST_FULLPOP ))
test_equal("stdev pa 1", 0, stdev( {100}, ST_IGNSTR, ST_FULLPOP  ))
test_equal("stdev pa text", 0, stdev( {"text"}, ST_ZEROSTR, ST_FULLPOP  ))
test_equal("stdev pa empty", {}, stdev( {}, ST_IGNSTR, ST_FULLPOP  ))

test_equal("Geometric mean", 2.8844991406148167646432766215602, geomean({2, "", -3, 4}, ST_IGNSTR))
test_equal("Geometric mean, positive", 2.8844991406148167646432766215602, geomean({2, "", 3, 4}, ST_IGNSTR))
test_equal("Geometric mean, no data", 1, geomean({"", {-3, 4}}, ST_IGNSTR))
test_equal("Geometric mean, atom", 9, geomean( 9 ) )
test_equal("Geometric mean, one number", 7, geomean( {7} ) )
test_equal("Geometric mean, with zero", 0, geomean( {1,2,0}) )

test_equal("Harmonic mean", 36/13, harmean({2, "", 3, 4}, ST_IGNSTR))
test_equal("HGeometric mean, no data", 0, harmean({"", {-3, 4}}, ST_IGNSTR))
test_equal("harmean one number", 5, harmean( {5} ) )

test_equal("avedev list", 1.99047619047619, avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"}, ST_IGNSTR ))
test_equal("avedev text", {}, avedev( {"text"}, ST_IGNSTR ))
test_equal("avedev empty", {}, avedev( {}, ST_IGNSTR ))
test_equal("avedev one number", 0, avedev( {1}, ST_ALLNUM ) )

test_equal("sum central moments 1", -8.526512829e-14, sum_central_moments("the cat is the hatter", 1)) --> -8.526512829e-14
test_equal("sum central moments 2", 19220.5714285714, sum_central_moments("the cat is the hatter", 2)) --> 19220.57143      
test_equal("sum central moments 3", -811341.551020408, sum_central_moments("the cat is the hatter", 3)) --> -811341.551      

atom CENTRAL_MOMENT4 = 56824083.708454810082912
ifdef BSD and BITS64 then
	-- We don't have powl on BSD, so the calculation is slightly different due to floating point casts
	CENTRAL_MOMENT4 = 56824083.7084547973681765143
elsedef
		
end ifdef
test_equal("sum central moments 4", CENTRAL_MOMENT4, sum_central_moments("the cat is the hatter", 4)) --> 56824083.71 ? 

test_equal("central moment no numbers", 0, central_moment( {}, 1 ) )

test_equal("sum atom", 9.5, sum( 9.5 ) )

test_equal("average atom", 4.3, average( 4.3 ) )
test_equal("average no numbers", {}, average( {} ) )


test_equal("smallest integers and text", 1,  smallest( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"} ) ) -- Ans: 1 
test_equal("smallest text", {}, smallest( {"just", "text"} ) )
test_equal("smallest atom", 6.2, smallest( 6.2 ) )

test_equal("skewness #1", -1.36166186, skewness("the cat is the hatter"))
test_equal("skewness #2", 0.1093730315, skewness("thecatisthehatter") ) 
test_equal("skewness atom", 5.9, skewness( 5.9 ) )
test_equal("skewness no data", {}, skewness( {} ) )

test_equal( "raw frequency", 
	{
		{5,116},
		{4,32},
		{3,104},
		{3,101},
		{2,97},
		{1,115},
		{1,114},
		{1,105},
		{1,99}
	},
	raw_frequency("the cat is the hatter") )
test_equal( "raw frequency atom", {{1, 6}}, raw_frequency( 6 ) )
test_equal( "raw frequency no data", {{1,{}}}, raw_frequency( {} ) )

test_equal( "range", {1, 16, 15, 8.5} , range( {7,2,8,5,6,6,4,8,6,16,3,3,4,1,8,"text"} ) ) -- Ans: {1, 16, 15, 8.5} 
test_equal( "range atom", {4,4,0,4}, range( 4 ) )
test_equal( "range no data", {}, range( {} ) )

test_equal( "moving average #1", {5.8, 5.4, 5.5, 5.1, 4.7, 4.9}, movavg( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8}, 10 )  )
test_equal( "moving average #2,", {4.5, 5, 6.5, 5.5} , movavg( {7,2,8,5,6}, 2 )  )
test_equal( "moving average #3", {3.25, 6.5, 5.75, 5.75}, movavg( {7,2,8,5,6}, {0.5, 1.5} ) )
test_equal( "moving average #4", {5.8, 5.4, 5.5, 5.1, 4.7, 4.9} , movavg( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8}, 10 )  )
test_equal( "moving average #5",  {3.25, 6.5, 5.75, 5.75}, movavg( {7,2,8,5,6}, {0.5, 1.5} )  )
test_equal( "moving average atom", {99}, movavg( 99, 1 ) )
test_equal( "moving average atom fractional period", {}, movavg( 99, 0.5 ) )
test_equal( "moving average shorter than period", {0.5}, movavg( {1}, 2 ) )
test_equal( "moving average no data", {}, movavg( {}, 1 ) )

test_equal( "count atom", 1, count( 9.45 ) )

test_equal( "mode #1", {6}, mode( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,4} ))
test_equal( "mode #2", {8,6}, mode( {8,2,8,5,6,6,4,8,6,6,3,3,4,1,8,4} ) )
test_equal( "mode empty", {}, mode( {} ) )

test_equal( "median #1", 5.5, median( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,4} ) )
test_equal( "median #2", 1.5, median( {1,2} ) )
test_equal( "median atom", 3, median( 3 ) )
test_equal( "median no data", {}, median( {} ) )

test_equal( "largest #1", 8, largest( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"} ) ) -- Ans: 8 
test_equal( "largest #2", {},  largest( {"just","text"} ) )
test_equal( "largest atom", 5, largest( 5 ) )

test_equal( "kurtosis #1", -1.737889192, kurtosis("thecatisthehatter"))     --> -1.737889192 
test_equal( "kurtosis atom", 5, kurtosis( 5 ) )
test_equal( "kurtosis empty", {0}, kurtosis( {} ) )
test_equal( "kurtosis sd = 0", {1}, kurtosis( {1, 1} ) )

test_equal( "exp moving average #1",  {6.65,3.1625,6.790625,5.44765625,5.861914063}, emovavg( {7,2,8,5,6}, 0.75 )  )
test_equal( "exp moving average #2",  {5.95,4.9625,5.721875,5.54140625,5.656054687} , emovavg( {7,2,8,5,6}, 0.25 )  )
test_equal( "exp moving average #3",  {6.066666667,4.711111111,5.807407407,5.538271605,5.69218107} , emovavg( {7,2,8,5,6}, -1 )   )
test_equal( "exp moving average atom", {3}, emovavg( 3, 0.5 ) )
test_equal( "exp moving average no data", {}, emovavg( {}, 0.5 ) )

function near(atom a, atom b, atom most)
	return a >= b - most and a <= b + most
end function
test_equal("median of two", 3, median({5, 1}))
test_equal("median of two, in order", 1.5, median({1, 2}))
test_equal("median of three", 3, median({1, 100, 3}))
test_equal("median of an even number of texts", "b", median({"d", "b", "a", "c"}))
test_equal("median of an even count without the texts", 1.5, median({2, "a", 1}, ST_IGNSTR))
test_true("geometric mean of many", near(geomean(repeat(10, 400)), 10, 1e-9))
test_true("geometric mean of small ones", near(geomean(repeat(0.001, 400)), 0.001, 1e-12))
test_true("geometric mean of large and small", near(geomean({1e200, 1e-200, 1e300, 1e-300, 4, 1}), power(4, 1/6), 1e-9))
test_equal("geometric mean of an odd number of negative ones", 2, geomean({-2, 2, 2}))
test_true("harmonic mean of many", near(harmean(repeat(10, 2000)), 10, 1e-9))
test_equal("harmonic mean, inverses that cancel out", 0, harmean({3, "abc", -2, 6}, ST_IGNSTR))
test_equal("harmonic mean, with zeros", {0, 0}, {harmean({1, 0, 2}), harmean({0, 0})})
test_equal("harmonic mean, no data", 0, harmean({}))
sequence many = {}
for i = 1 to 3000 do
	many &= remainder(i * 7919, 1000)
end for
sequence counted = raw_frequency(many)
test_equal("raw frequency of many", {1000, {3, 999}, {3, 0}}, {length(counted), counted[1], counted[$]})
test_equal("mode of many", 1000, length(mode(many)))

test_equal("exp moving average with a text", {7.25, "a", 7.625}, emovavg({7, "a", 8}, 0.5))
test_equal("exp moving average of texts only", {"a", "b"}, emovavg({"a", "b"}, 0.5))
test_equal("exp moving average, a text does not count", {5, "a"}, emovavg({5, "a"}, -1))
test_equal("sum_central_moments, without the texts", 0.5, sum_central_moments({1, 2, "a"}, 2, ST_IGNSTR))
test_equal("sum_central_moments, texts are 0", 2, sum_central_moments({1, 2, "a"}, 2, ST_ZEROSTR))
test_equal("skewness, all the same", 0, skewness({5, 5, 5}))
test_equal("skewness of one", 0, skewness({5}))

test_report()

