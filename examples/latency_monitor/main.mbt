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

    // Merge serialized node sketches into a cluster-wide sketch in one call
    let cluster = node_a.copy()
    cluster.merge_all([
      @kll.KllDoublesSketch::from_bytes(node_b.to_bytes()),
      @kll.KllDoublesSketch::from_bytes(node_c.to_bytes()),
    ])

    let n = cluster.get_n()
    let max_bytes = @kll.KllDoublesSketch::max_serialized_size_bytes(200, n)
    println(
      "Cluster latency sketch: n=\{n}, compact=\{cluster.get_serialized_size_bytes()}B (bound=\{max_bytes}B)",
    )
    println(
      "median=\{cluster.get_median()}ms, p90=\{cluster.get_percentile(90.0)}ms, p95=\{cluster.get_percentile(95.0)}ms, p99=\{cluster.get_percentile(99.0)}ms, p99.9=\{cluster.get_percentile(99.9)}ms",
    )

    // Logarithmic histogram buckets for wide-range latency distribution
    let log_splits = @kll.evenly_log_spaced(10.0, 300.0, 4)
    let pmf = cluster.get_pmf(log_splits)
    println(
      "Log-spaced PMF (5 buckets across 10..300ms): \{pmf[0]}, \{pmf[1]}, \{pmf[2]}, \{pmf[3]}, \{pmf[4]}",
    )

    // Equal-weight range partition boundaries for distributed sharding
    let pb = cluster.get_partition_boundaries(4)
    println(
      "4-way partition boundaries: \{pb.boundaries[0]} .. \{pb.boundaries[1]} .. \{pb.boundaries[2]} .. \{pb.boundaries[3]} .. \{pb.boundaries[4]}",
    )

    // Downsample k=200 -> k=64 for compact archival storage
    let archive = cluster.down_sample(64)
    println(
      "Archived sketch (k=64): \{archive.get_serialized_size_bytes()}B, median=\{archive.get_median()}ms",
    )
  } catch {
    e => println("Error: \{e}")
  }
}
