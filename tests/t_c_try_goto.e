-- goto cannot enter a try
goto "inside"
try
	label "inside"
	? 1
catch problem
	? problem
end try
