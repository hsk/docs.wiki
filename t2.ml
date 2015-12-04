	let n =
		let rec loop1 i r =
			if i >= 10 then r else
			let rec loop j r =
				if (j >= i) then r else
				loop(j+1)(j+r)
			in
			loop1(i+1)(loop 0 r)
		in loop1 0 0
	in Printf.printf "%d\n" n

