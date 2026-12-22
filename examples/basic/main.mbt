///|
fn format_doubles(arr : Array[Double]) -> String {
  let sb = StringBuilder()
  sb.write_string("[")
  for i = 0; i < arr.length(); i = i + 1 {
    if i > 0 {
      sb.write_string(", ")
    }
    sb.write_string("\{arr[i]}")
  }
  sb.write_string("]")
  sb.to_string()
}

///|
fn main {
  try {
    let sketch = @kll.KllDoublesSketch::new(k=200)
    for i = 1; i <= 10000; i = i + 1 {
      sketch.update(i.to_double())
    }
    println(sketch.summary())
    let p50 = sketch.get_quantile(0.5, criteria=Inclusive)
    let p95 = sketch.get_quantile(0.95, criteria=Inclusive)
    let p99 = sketch.get_quantile(0.99, criteria=Inclusive)
    println("p50=\{p50}, p95=\{p95}, p99=\{p99}")

    let r_inc = sketch.get_rank(5000.0, criteria=Inclusive)
    let r_exc = sketch.get_rank(5000.0, criteria=Exclusive)
    println("rank(5000.0): inclusive=\{r_inc}, exclusive=\{r_exc}")

    let splits = [2500.0, 5000.0, 7500.0]
    let cdf = sketch.get_cdf(splits)
    let pmf = sketch.get_pmf(splits)
    println("CDF at [2500, 5000, 7500]: \{format_doubles(cdf)}")
    println("PMF at [2500, 5000, 7500]: \{format_doubles(pmf)}")
  } catch {
    e => println("Error: \{e}")
  }
}
