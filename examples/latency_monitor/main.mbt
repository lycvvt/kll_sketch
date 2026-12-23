///|
fn main {
  try {
    // Simulate 3 API gateway nodes recording request latencies (ms)
    let node_a = @kll.KllDoublesSketch::new_with_seed(k=200, 1001UL)
    let node_b = @kll.KllDoublesSketch::new_with_seed(k=200, 1002UL)
    let node_c = @kll.KllDoublesSketch::new_with_seed(k=200, 1003UL)

    let batch_a = Array::makei(4000, fn(i) { 10.0 + (i % 50).to_double() })
    let batch_b = Array::makei(4000, fn(i) { 15.0 + (i % 80).to_double() })
    let batch_c = Array::makei(2000, fn(i) {
      if i % 50 == 0 {
        250.0 + (i % 100).to_double()
      } else {
        12.0 + (i % 40).to_double()
      }
    })

    node_a.update_all(batch_a)
    node_b.update_all(batch_b)
    node_c.update_all(batch_c)

    // Merge serialized node sketches into a cluster-wide sketch
    let cluster = node_a.copy()
    cluster.merge(@kll.KllDoublesSketch::from_bytes(node_b.to_bytes()))
    cluster.merge(@kll.KllDoublesSketch::from_bytes(node_c.to_bytes()))

    let n = cluster.get_n()
    let max_bytes = @kll.KllDoublesSketch::max_serialized_size_bytes(200, n)
    println(
      "Cluster latency sketch: n=\{n}, compact=\{cluster.get_serialized_size_bytes()}B (bound=\{max_bytes}B)",
    )

    let pct_ranks = [0.5, 0.9, 0.95, 0.99, 0.999]
    let pcts = cluster.get_quantiles(pct_ranks)
    println(
      "p50=\{pcts[0]}ms, p90=\{pcts[1]}ms, p95=\{pcts[2]}ms, p99=\{pcts[3]}ms, p99.9=\{pcts[4]}ms",
    )

    let buckets = [20.0, 50.0, 100.0, 200.0]
    let pmf = cluster.get_pmf(buckets)
    println(
      "SLA buckets (<20, 20-50, 50-100, 100-200, >=200 ms): \{pmf[0]}, \{pmf[1]}, \{pmf[2]}, \{pmf[3]}, \{pmf[4]}",
    )

    let deciles = cluster.get_quantiles(@kll.equally_spaced_ranks(10))
    println("Min=\{deciles[0]}ms, Median=\{deciles[5]}ms, Max=\{deciles[10]}ms")
  } catch {
    e => println("Error: \{e}")
  }
}
