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

    // Generic KllItemsSketch[String] for arbitrary Compare types (with UTF-8 binary SerDe)
    let str_sketch : @kll.KllItemsSketch[String] = @kll.KllItemsSketch::new(
      k=200,
    )
    for i = 0; i < 1000; i = i + 1 {
      str_sketch.update("key_" + (1000 + i).to_string())
    }
    let str_bytes = str_sketch.to_bytes_with(@kll.encode_string_utf8)
    let str_rt = @kll.KllItemsSketch::from_bytes_with(
      str_bytes, @kll.decode_string_utf8,
    )
    println(
      "Items[String] n=\{str_rt.get_n()}, bytes=\{str_bytes.length()}, median=\{str_rt.get_median()}, p90=\{str_rt.get_quantile(0.9)}",
    )
  } catch {
    e => println("Error: \{e}")
  }
}
