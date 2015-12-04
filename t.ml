	let n =
		let i = 10 in
		let rec loop j r =
			if (j >= i) then r
			else loop(j+1)(j+r)
		in loop 0 0
	in print_int n

