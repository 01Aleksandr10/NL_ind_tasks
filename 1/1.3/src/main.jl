using Base.Threads

function scan_sensor(path, target, tolerance)
    best=(0,0,0); current=0; start=0; previous=nothing
    open(path,"r") do io
        for (line_no,line) in enumerate(eachline(io))
            fields=split(line,',');length(fields)==2 || error("$path:$line_no: expected time,value")
            t=tryparse(Int,strip(fields[1]));v=tryparse(Float64,strip(fields[2]))
            (t!==nothing && v!==nothing && isfinite(v)) || error("$path:$line_no: invalid number")
            (previous===nothing || t>=previous) || error("$path:$line_no: time is decreasing")
            previous=t
            if abs(v-target)<=tolerance
                if current==0;start=t;end
                current+=1
                if current>best[3];best=(start,t,current);end
            else
                current=0
            end
        end
    end
    best
end
function parallel_scan(files,target,tolerance,workers)
    queue=Channel{Tuple{Int,String}}(length(files))
    for item in enumerate(files);put!(queue,item);end
    close(queue);result=Vector{Any}(undef,length(files))
    tasks=[Threads.@spawn begin
        for (i,path) in queue
            result[i]=try scan_sensor(path,target,tolerance) catch e; e end
        end
    end for _ in 1:min(workers,length(files))]
    foreach(fetch,tasks)
    for r in result;if r isa Exception;throw(r);end;end
    result
end
function main()
    length(ARGS)>=4 || error("Usage: main.jl TARGET TOLERANCE WORKERS FILE...")
    target=parse(Float64,ARGS[1]);tolerance=parse(Float64,ARGS[2]);workers=parse(Int,ARGS[3]);files=ARGS[4:end]
    isfinite(target)&&isfinite(tolerance)&&tolerance>=0 || error("Invalid target/tolerance")
    1<=workers<=256 || error("Workers must be 1..256")
    sequential=map(p->scan_sensor(p,target,tolerance),files)
    elapsed=@elapsed results=parallel_scan(files,target,tolerance,workers)
    results==sequential || error("Parallel mismatch")
    for (path,(first,last,count)) in zip(files,results)
        println(basename(path),"\t",count==0 ? "NONE" : "$first $last $count")
    end
    println("Equal to sequential: true; runtime threads: ",Threads.nthreads(),"; seconds: ",elapsed)
end
try main() catch e;println(stderr,"ERROR: ",sprint(showerror,e));exit(1);end
