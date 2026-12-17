let fail message = failwith message
let generate n depth =
  let results = ref [] in
  let rec search opened stack text =
    if opened = n && stack = [] then results := text :: !results
    else begin
      if opened < n && List.length stack < depth then begin
        search (opened+1) (')'::stack) (text ^ "(");
        search (opened+1) (']'::stack) (text ^ "[")
      end;
      match stack with
      | closing::rest -> search opened rest (text ^ String.make 1 closing)
      | [] -> ()
    end
  in search 0 [] ""; List.sort String.compare !results

let () =
  try
    if Array.length Sys.argv <> 2 then fail "Usage: ocaml main.ml INPUT.txt";
    let ic = open_in Sys.argv.(1) in
    let text = Fun.protect ~finally:(fun () -> close_in ic)
      (fun () -> really_input_string ic (in_channel_length ic)) in
    let tokens = String.split_on_char ' ' (String.map (fun c -> if c='\n'||c='\r'||c='\t' then ' ' else c) text)
      |> List.filter ((<>) "") in
    let n,d = match tokens with [a;b] -> int_of_string a,int_of_string b | _ -> fail "Expected N DEPTH" in
    if n<0 || n>6 || d<0 || d>n then fail "Require 0 <= depth <= n <= 6";
    let results=generate n d in
    List.iter (fun s -> print_endline (if s="" then "<empty>" else s)) results;
    Printf.printf "Count: %d\n" (List.length results)
  with ex -> prerr_endline ("ERROR: " ^ Printexc.to_string ex); exit 1
