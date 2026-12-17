open System
open System.IO

let appendWithOverlap (current:string) (fragment:string) =
    if current.Contains fragment then current
    else
        let mutable overlap = 0
        for size in 1 .. min current.Length fragment.Length do
            if current.EndsWith(fragment.Substring(0,size), StringComparison.Ordinal) then overlap <- size
        current + fragment.Substring(overlap)

let shortestSuperstring (input:string array) =
    let distinct = Array.distinct input
    let fragments = distinct |> Array.filter (fun x -> not (distinct |> Array.exists (fun y -> x<>y && y.Contains x)))
    let mutable best = String.concat "" fragments
    let mutable bestOrder = Array.toList fragments
    let rec search current remaining reversedOrder =
        if String.length current <= best.Length then
            match remaining with
            | [] ->
                if current.Length < best.Length || String.CompareOrdinal(current,best)<0 then
                    best <- current
                    bestOrder <- List.rev reversedOrder
            | _ ->
                for index in remaining do
                    let fragment = fragments[index]
                    search (appendWithOverlap current fragment)
                        (List.filter ((<>) index) remaining) (fragment::reversedOrder)
    search "" [0 .. fragments.Length-1] []
    best,bestOrder

try
    let args = fsi.CommandLineArgs |> Array.skip 1
    if args.Length<>1 then failwith "Usage: dotnet fsi main.fsx INPUT.txt"
    let fragments=File.ReadAllLines(args[0])
    if fragments.Length<1 || fragments.Length>9 then failwith "Expected 1..9 fragments"
    if fragments |> Array.exists (fun s -> s.Length<1 || s.Length>30 || Seq.exists (fun c -> c<'a'||c>'z') s) then
        failwith "Fragments must contain 1..30 lowercase ASCII letters"
    let result,order=shortestSuperstring fragments
    printfn "Result: %s\nLength: %d\nOrder: %s" result result.Length (String.concat " -> " order)
with ex -> eprintfn "ERROR: %s" ex.Message; exit 1
