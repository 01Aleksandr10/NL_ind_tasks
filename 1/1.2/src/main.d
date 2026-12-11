import std.stdio, std.file, std.string, std.conv, std.algorithm, std.array;
import core.thread;

class Worker {
    string[] sequences; size_t k; ulong[string] counts; string error;
    this(string[] s,size_t length){sequences=s;k=length;}
    void run(){try{
        foreach(s;sequences) if(s.length>=k)
            foreach(i;0..s.length-k+1) counts[s[i..i+k]]++;
    }catch(Exception e){error=e.msg;}}
}
ulong[string] countSequential(string[] lines,size_t k){
    auto job=new Worker(lines,k);job.run();enforce(job.error.length==0,job.error);return job.counts;
}
void enforce(bool ok,string message){if(!ok)throw new Exception(message);}
int main(string[] args){try{
    enforce(args.length==4,"Usage: program INPUT.txt K THREADS");
    int ki=to!int(args[2]),ni=to!int(args[3]);
    enforce(ki>=2&&ki<=8,"K must be 2..8");enforce(ni>=1&&ni<=256,"Threads must be 1..256");
    auto lines=readText(args[1]).splitLines();
    foreach(i,s;lines)foreach(c;s)enforce("ACGT".indexOf(c)>=0,"Invalid DNA symbol on line "~to!string(i+1));
    size_t n=min(cast(size_t)ni,max(cast(size_t)1,lines.length));
    Worker[] jobs;Thread[] threads;
    foreach(id;0..n){string[] part;foreach(i,s;lines)if(i%n==id)part~=s;
        auto job=new Worker(part,cast(size_t)ki);jobs~=job;auto t=new Thread(&job.run);threads~=t;t.start();}
    ulong[string] total;
    foreach(i,t;threads){t.join();enforce(jobs[i].error.length==0,jobs[i].error);foreach(word,value;jobs[i].counts)total[word]+=value;}
    auto baseline=countSequential(lines,cast(size_t)ki);enforce(total==baseline,"Parallel mismatch");
    auto words=total.keys.array;sort(words);foreach(word;words)writeln(word,"\t",total[word]);
    writeln("Sequences: ",lines.length,"; workers: ",n,"; equal to sequential: true");return 0;
}catch(Exception e){stderr.writeln("ERROR: ",e.msg);return 1;}}
