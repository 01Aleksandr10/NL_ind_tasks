use std::{env,fs,process,sync::Arc,thread,time::Instant};
type Image=Vec<Vec<u8>>;
fn read_pgm(path:&str)->Result<Image,String>{
    let text=fs::read_to_string(path).map_err(|e|e.to_string())?;
    let clean=text.lines().map(|l|l.split('#').next().unwrap_or("")).collect::<Vec<_>>().join("\n");
    let mut t=clean.split_whitespace();
    if t.next()!=Some("P2"){return Err("Expected PGM P2".into())}
    let mut number=||t.next().ok_or("Missing header")?.parse::<usize>().map_err(|_|"Invalid number");
    let w=number()?;let h=number()?;let max=number()?;
    if w==0||h==0||w.checked_mul(h).unwrap_or(usize::MAX)>16_000_000||max!=255{return Err("Invalid dimensions or max value (must be 255)".into())}
    let values=t.map(|s|s.parse::<u8>().map_err(|_|"Invalid pixel".to_string())).collect::<Result<Vec<_>,_>>()?;
    if values.len()!=w*h{return Err("Pixel count does not match dimensions".into())}
    Ok(values.chunks(w).map(|r|r.to_vec()).collect())
}
fn filter_row(image:&Image,y:usize)->Vec<u8>{
    let h=image.len();let w=image[0].len();let mut result=image[y].clone();
    if y==0||y+1==h||w<3{return result}
    for x in 1..w-1{
        let mut window=[0u8;9];let mut k=0;
        for row in &image[y-1..=y+1]{for &v in &row[x-1..=x+1]{window[k]=v;k+=1;}}
        window.sort_unstable();result[x]=window[4];
    } result
}
fn parallel_filter(image:Arc<Image>,workers:usize)->Result<Image,String>{
    let h=image.len();let n=workers.min(h);let mut handles=Vec::new();
    for id in 0..n{let data=Arc::clone(&image);handles.push(thread::spawn(move||{
        (id..data.len()).step_by(n).map(|y|(y,filter_row(&data,y))).collect::<Vec<_>>()
    }));}
    let mut result=vec![Vec::new();h];
    for handle in handles{for(y,row)in handle.join().map_err(|_|"Worker panicked")?{result[y]=row;}}
    Ok(result)
}
fn run()->Result<(),String>{
    let a:Vec<_>=env::args().collect();if a.len()!=4{return Err("Usage: program INPUT.pgm OUTPUT.pgm THREADS".into())}
    let n:usize=a[3].parse().map_err(|_|"Invalid thread count")?;if n==0||n>256{return Err("Threads must be 1..256".into())}
    let data=Arc::new(read_pgm(&a[1])?);let start=Instant::now();
    let sequential:Image=(0..data.len()).map(|y|filter_row(&data,y)).collect();let serial_time=start.elapsed();
    let start=Instant::now();let parallel=parallel_filter(Arc::clone(&data),n)?;let parallel_time=start.elapsed();
    if parallel!=sequential{return Err("Sequential/parallel mismatch".into())}
    let mut output=format!("P2\n{} {}\n255\n",parallel[0].len(),parallel.len());
    for row in parallel{output.push_str(&row.iter().map(|v|v.to_string()).collect::<Vec<_>>().join(" "));output.push('\n');}
    fs::write(&a[2],output).map_err(|e|e.to_string())?;
    println!("Saved: {}\nEqual to sequential: true\nSequential: {:?}\nParallel: {:?}",a[2],serial_time,parallel_time);Ok(())
}
fn main(){if let Err(e)=run(){eprintln!("ERROR: {e}");process::exit(1)}}
