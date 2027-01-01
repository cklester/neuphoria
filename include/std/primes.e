--****
-- # Prime numbers
--
-- ```
-- ? prime_list(20)       -- {2, 3, 5, 7, 11, 13, 17, 19}
-- ? next_prime(1000)     -- 1009
-- ```
--
-- The primes that [`prime_list`] and [`next_prime`] found are kept, so a second call is fast.
namespace primes

include std/search.e

sequence list_of_primes  = {2,3} -- Initial seedings.

--****
-- ## Routines

--**
-- Gives the prime numbers up to a number, and one more, within a given time.
--
-- Parameters:
-- - `approx_limit`: the last prime is this number, or the first prime after it
-- - `time_limit_p`: how many seconds it may take. With -1 it can take as long as it needs
--
-- Returns:
-- The primes, smallest first. If the time was over, the last one is less than `approx_limit`.
--
-- Other tasks get their turn while it works.
--
-- Example:
-- ```
-- ? calc_primes(30)     -- {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31}
-- ```
--
-- See Also:
-- [`prime_list`], [`next_prime`]

public function calc_primes(integer approx_limit, atom time_limit_p = 10)
	sequence result_
	integer candidate_
	integer pos_
	atom time_out_
	integer maxp_
	integer maxf_
	integer maxf_idx
	integer next_trigger
	integer growth

	-- First we check to see if we have already got the requested value.	
	if approx_limit <= list_of_primes[$] then
		pos_ = search:binary_search(approx_limit, list_of_primes)
		if pos_ < 0 then
			pos_ = (-pos_)
		end if
		-- Already got it.
		return list_of_primes[1..pos_]
	end if
	
	-- Record the largest known prime (so far) and its index.
	pos_ = length(list_of_primes)
	candidate_ = list_of_primes[$]
	
	-- Calculate the largest possible factor for the largest known prime, and its index.
	maxf_ = floor(power(candidate_, 0.5))
	maxf_idx = search:binary_search(maxf_, list_of_primes)
	if maxf_idx < 0 then
		maxf_idx = (-maxf_idx)
		maxf_ = list_of_primes[maxf_idx]
	end if
	-- Calculate what the trigger is for when we need to go to the next maximum factor value.
	next_trigger = list_of_primes[maxf_idx+1]
	next_trigger *= next_trigger
	
	-- Pre-allocate space for the new values. This allocates more than we will
	-- need so the return value takes a slice up to the last stored prime.
	growth = floor(approx_limit  / 3.5) - length(list_of_primes)
	if growth <= 0 then
		growth = length(list_of_primes)
	end if
	result_ = list_of_primes & repeat(0, growth)

	-- Calculate when we must stop running. A negative value is really equivalent
	-- to a little over three years from now.
	if time_limit_p < 0 then
		time_out_ = time() + 100_000_000
	else
		time_out_ = time() + time_limit_p
	end if
	
	while time_out_ >= time()  label "MW" do
		-- As this could run for a significant amount of time,
		-- yield to any other tasks that might be ready.
		task_yield()

		-- Get the next candidate value to examine.		
		candidate_ += 2
		
		-- If this is at or past the factor trigger point
		-- pluck out the next maximum factor and calculate
		-- the next trigger.
		if candidate_ >= next_trigger then
			maxf_idx += 1
			maxf_ = result_[maxf_idx]
			next_trigger = result_[maxf_idx+1]
			next_trigger *= next_trigger
		end if
		
		-- Examine the candidate.
		for i = 2 to pos_ do
			-- If this potential factor is larger than the 'maximum' factor
			-- then we don't need to examine any more. The candidate is a prime.
			maxp_ = result_[i]
			if maxp_ > maxf_ then
				exit
			end if
			
			-- If it is divisible by any known prime then
			-- we go get another candidate value.
			if remainder(candidate_, maxp_) = 0 then
				continue "MW"
			end if
		end for
		
		-- Store it in the result, making sure that the result sequence is larger enough.
		pos_ += 1
		if pos_ >= length(result_) then
			result_ &= repeat(0, 1000)
		end if
		result_[pos_] = candidate_
		
		-- If the value just stored is larger or equal to the requested value
		-- then we can stop running.
		if candidate_ >= approx_limit then
			exit
		end if
	end while

	return result_[1..pos_]
end function


-- From here on, next_prime() looks at the numbers after n only. Before, it is as well to
-- find and keep all primes up to n.
constant FAR = 1_000_000

function prime_from(integer n, object fail_signal_p, atom time_out_p)
	atom start = time()
	-- the largest number that has to be tried as a factor. The next prime is near n: its
	-- square root is less than 1 larger.
	integer largest = floor(power(n, 0.5)) + 2, in_list = largest
	if in_list > FAR then
		in_list = FAR -- after these, all odd numbers are tried
	end if
	if list_of_primes[$] < in_list then
		list_of_primes = calc_primes(in_list, time_out_p)
		if list_of_primes[$] < in_list then
			return fail_signal_p
		end if
	end if
	if remainder(n, 2) = 0 then
		n += 1
	end if
	while time_out_p < 0 or time() - start <= time_out_p label "candidate" do
		for i = 2 to length(list_of_primes) do
			if list_of_primes[i] > largest then
				exit
			end if
			if remainder(n, list_of_primes[i]) = 0 then
				n += 2
				continue "candidate"
			end if
		end for
		for factor = list_of_primes[$] + 2 to largest by 2 do
			if remainder(n, factor) = 0 then
				n += 2
				continue "candidate"
			end if
			if remainder(factor, 10_000) = 1 and time_out_p >= 0
			and time() - start > time_out_p then
				return fail_signal_p
			end if
		end for
		return n
	end while
	return fail_signal_p
end function

--**
-- Gives a number if it is prime, and otherwise the first prime after it.
--
-- Parameters:
-- - `n`: the number
-- - `fail_signal_p`: what to return if `n` is less than 0, or if the time is over
-- - `time_out_p`: how many seconds it may take
--
-- Returns:
-- The prime, or `fail_signal_p`.
--
-- Example:
-- ```
-- ? next_prime(997)            -- 997
-- ? next_prime(998)            -- 1009
-- ? next_prime(100_000_000)    -- 100000007
-- ? next_prime(-5)             -- -1
-- ```
--
-- To find out if a number is prime:
--
-- ```
-- integer n = 91
-- ? next_prime(n) = n          -- 0
-- ```
--
-- See Also:
-- [`prime_list`]

public function next_prime(integer n, object fail_signal_p = -1, atom time_out_p = 1)
	integer i

	if n < 0 then
		return fail_signal_p
	end if
	if list_of_primes[$] < n then
		if n > FAR then
			return prime_from(n, fail_signal_p, time_out_p)
		end if
		list_of_primes = calc_primes(n,time_out_p)
	end if
	if n > list_of_primes[$] then
		return fail_signal_p
	end if
	-- Assumes that most searches will be less than about 1000
	if n < 1009 and 1009 <= list_of_primes[$] then
		i = search:binary_search(n, list_of_primes, ,169)
	else
		i = search:binary_search(n, list_of_primes)
	end if
	if i < 0 then
		i = (-i)
	end if
	return list_of_primes[i]

end function

--**
-- Gives the prime numbers up to a number.
--
-- Parameters:
-- - `top_prime_p`: the number. With 0, the result is all the primes that were found so far
--
-- Returns:
-- The primes, smallest first. They end with `top_prime_p` itself if that is prime.
--
-- It takes as long as it needs: for ten million, about a second. [`calc_primes`] can stop after a
-- given time.
--
-- Example:
-- ```
-- ? prime_list(30)     -- {2, 3, 5, 7, 11, 13, 17, 19, 23, 29}
-- ```
--
-- See Also:
-- [`next_prime`], [`calc_primes`]
public function prime_list(integer top_prime_p = 0)
	integer index_
	
	if top_prime_p <= 0 then
		return list_of_primes
	end if
	
	if list_of_primes[$] < top_prime_p then
		list_of_primes = calc_primes(top_prime_p, -1)
	end if
	
	index_ = search:binary_search(top_prime_p, list_of_primes)
	if index_ < 0 then
		index_ = - index_
	end if
	if list_of_primes[index_] > top_prime_p then
		index_ -= 1
	end if
	
	return list_of_primes[1 .. index_]
end function	
