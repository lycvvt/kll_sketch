///|
#derive(Eq, Compare)
struct LatencyEvent {
  latency_ms : Int32
  endpoint : String
}

///|
fn zero_pad_6(n : Int32) -> String {
  let s = n.to_string()
  let mut pad = ""
  for i = s.length(); i < 6; i = i + 1 {
    pad = pad + "0"
  }
  pad + s
}

///|
test "KllItemsSketch[String]: empty, exact, estimation, merge, downsample, and partitions" {
  let empty : @kll_sketch.KllItemsSketch[String] = @kll_sketch.KllItemsSketch::new()
  assert_eq(empty.is_empty(), true)
  assert_eq(empty.get_n(), 0L)
  assert_true(
    capture_err(() => empty.get_min_item())
    is Some(@kll_sketch.KllError::EmptySketch(_)),
  )

  // Estimation mode over 10,000 fixed-width lexicographically ordered strings
  let sk : @kll_sketch.KllItemsSketch[String] = @kll_sketch.KllItemsSketch::new(
    k=200,
  )
  for i = 0; i < 10000; i = i + 1 {
    sk.update(zero_pad_6(i))
  }
  assert_eq(sk.get_n(), 10000L)
  assert_eq(sk.is_estimation_mode(), true)
  assert_eq(sk.get_min_item(), "000000")
  assert_eq(sk.get_max_item(), "009999")

  let eps = sk.get_normalized_rank_error(false)
  let r5000 = sk.get_rank("005000", criteria=Inclusive)
  assert_true((r5000 - 0.5).abs() <= eps)

  let splits = ["002500", "005000", "007500"]
  let cdf = sk.get_cdf(splits)
  let pmf = sk.get_pmf(splits)
  assert_eq(cdf.length(), 4)
  assert_eq(pmf.length(), 4)
  assert_eq(cdf[3], 1.0)

  // Invalid split points rejected
  assert_true(
    capture_err(() => sk.get_cdf(["005000", "002500"]))
    is Some(@kll_sketch.KllError::InvalidSplitPoints(_)),
  )

  // Partition boundaries
  let pb = sk.get_partition_boundaries(4)
  assert_eq(pb.boundaries[0], "000000")
  assert_eq(pb.boundaries[4], "009999")
  assert_eq(pb.num_delta_items, [2500L, 2500L, 2500L, 2500L])

  // Merge two heterogeneous-k String sketches & verify source immutability
  let s2 : @kll_sketch.KllItemsSketch[String] = @kll_sketch.KllItemsSketch::new(
    k=100,
  )
  for i = 10000; i < 15000; i = i + 1 {
    s2.update(zero_pad_6(i))
  }
  sk.merge(s2)
  assert_eq(s2.get_n(), 5000L)
  assert_eq(sk.get_n(), 15000L)
  assert_eq(sk.get_min_k(), 100)
  assert_eq(sk.get_max_item(), "014999")

  // Self-merge rejected
  assert_true(
    capture_err(() => sk.merge(sk)) is Some(@kll_sketch.KllError::SelfMerge),
  )

  // Downsample & deep copy
  let compact = sk.down_sample(50)
  assert_eq(compact.get_k(), 50)
  assert_eq(compact.get_n(), 15000L)
  let cloned = compact.copy()
  cloned.reset()
  assert_eq(cloned.is_empty(), true)
  assert_eq(compact.get_n(), 15000L)

  // Total weighted sum invariant
  let mut w_sum = 0L
  for p in sk.iter_weighted() {
    w_sum = w_sum + p.1
  }
  assert_eq(w_sum, 15000L)
  assert_true(sk.summary(with_levels=true).contains("KllItemsSketch Summary"))
}

///|
test "KllItemsSketch with custom Compare struct" {
  let sk : @kll_sketch.KllItemsSketch[LatencyEvent] = @kll_sketch.KllItemsSketch::new(
    k=100,
  )
  let batch = Array::makei(2000, fn(i) {
    { latency_ms: i, endpoint: "/api/v1", }
  })
  sk.update_all(batch)
  assert_eq(sk.get_n(), 2000L)
  assert_eq(sk.get_min_item().latency_ms, 0)
  assert_eq(sk.get_max_item().latency_ms, 1999)
  let med = sk.get_median()
  assert_true(med.latency_ms >= 900 && med.latency_ms <= 1100)
  let p99 = sk.get_percentile(99.0)
  assert_true(p99.latency_ms >= 1900 && p99.latency_ms <= 1999)
}
