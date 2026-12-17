import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.time.format.ResolverStyle
import java.nio.file.Files
import java.nio.file.Path

def splitLog(String input, String directory, int limit) {
    if(limit<1) throw new IllegalArgumentException('Limit must be positive')
    Path dir=Path.of(directory);Files.createDirectories(dir)
    def format=DateTimeFormatter.ofPattern('uuuu-MM-dd HH:mm:ss').withResolverStyle(ResolverStyle.STRICT)
    LocalDateTime previous=null
    String date=null;int part=0;int written=0;long lineNumber=0
    def writer=null;def manifest=[];def current=null
    try {
        new File(input).withReader('UTF-8') { reader ->
            String line
            while((line=reader.readLine())!=null) {
                lineNumber++
                def fields=line.split('\t',2)
                if(fields.length!=2) throw new IllegalArgumentException("Line ${lineNumber}: expected timestamp<TAB>message")
                def time=LocalDateTime.parse(fields[0],format)
                if(previous!=null && time.isBefore(previous)) throw new IllegalArgumentException("Line ${lineNumber}: time is decreasing")
                previous=time;String newDate=time.toLocalDate().toString()
                if(newDate!=date || written==limit) {
                    if(writer!=null) {writer.close();writer=null}
                    part=(newDate==date ? part+1 : 1);date=newDate;written=0
                    String name=String.format('%s.%03d.log',date,part)
                    Path path=dir.resolve(name)
                    writer=Files.newBufferedWriter(path,java.nio.charset.StandardCharsets.UTF_8,java.nio.file.StandardOpenOption.CREATE_NEW)
                    current=[name:name,lines:0L];manifest<<current
                }
                writer.write(line);writer.newLine();written++;current.lines++
            }
        }
    } finally { if(writer!=null) writer.close() }
    Path report=dir.resolve('manifest.tsv')
    Files.newBufferedWriter(report,java.nio.charset.StandardCharsets.UTF_8,java.nio.file.StandardOpenOption.CREATE_NEW).withCloseable { out ->
        out.write('file\tlines\n');manifest.each {out.write("${it.name}\t${it.lines}\n")}
    }
    manifest.each {println "${it.name}\t${it.lines}"};println "Total: ${lineNumber}"
}
try {
    if(args.length!=3) throw new IllegalArgumentException('Usage: main.groovy INPUT.log OUTPUT_DIRECTORY LIMIT')
    splitLog(args[0],args[1],Integer.parseInt(args[2]))
} catch(Exception e) {System.err.println('ERROR: '+e.message);System.exit(1)}
