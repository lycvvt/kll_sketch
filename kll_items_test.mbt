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

///|
test "KllItemsSketch SerDe round-trip (empty, single, multi-level) and corruption rejection" {
  // 1. Empty round-trip
  let empty : @kll_sketch.KllItemsSketch[String] = @kll_sketch.KllItemsSketch::new(
    k=128,
  )
  let empty_bytes = empty.to_bytes_with(@kll_sketch.encode_string_utf8)
  assert_eq(empty_bytes.length(), 8)
  let empty_rt = @kll_sketch.KllItemsSketch::from_bytes_with(
    empty_bytes, @kll_sketch.decode_string_utf8,
  )
  assert_eq(empty_rt.is_empty(), true)
  assert_eq(empty_rt.get_k(), 128)

  // 2. Single-item round-trip (including multi-byte UTF-8)
  let single : @kll_sketch.KllItemsSketch[String] = @kll_sketch.KllItemsSketch::new(
    k=64,
  )
  single.update("你好_kll_🚀")
  let single_bytes = single.to_bytes_with(@kll_sketch.encode_string_utf8)
  let single_rt = @kll_sketch.KllItemsSketch::from_bytes_with(
    single_bytes, @kll_sketch.decode_string_utf8,
  )
  assert_eq(single_rt.get_n(), 1L)
  assert_eq(single_rt.get_min_item(), "你好_kll_🚀")
  assert_eq(single_rt.get_max_item(), "你好_kll_🚀")
  assert_eq(single_rt.get_median(), "你好_kll_🚀")

  // 3. Multi-level estimation round-trip
  let sk : @kll_sketch.KllItemsSketch[String] = @kll_sketch.KllItemsSketch::new(
    k=100,
  )
  for i = 0; i < 3000; i = i + 1 {
    sk.update(zero_pad_6(i))
  }
  let full_bytes = sk.to_bytes_with(@kll_sketch.encode_string_utf8)
  let full_rt = @kll_sketch.KllItemsSketch::from_bytes_with(
    full_bytes, @kll_sketch.decode_string_utf8,
  )
  assert_eq(full_rt.get_n(), 3000L)
  assert_eq(full_rt.get_k(), 100)
  assert_eq(full_rt.get_num_retained(), sk.get_num_retained())
  assert_eq(full_rt.get_min_item(), "000000")
  assert_eq(full_rt.get_max_item(), "002999")
  assert_eq(full_rt.get_median(), sk.get_median())
  assert_eq(full_rt.get_rank("001500"), sk.get_rank("001500"))

  // 4. Corruption checks: truncated, trailing byte, invalid UTF-8, bad length
  let trunc = Bytes::from_array(
    FixedArray::makei(full_bytes.length() - 3, fn(i) { full_bytes[i] }),
  )
  assert_true(
    capture_err(() => {
      @kll_sketch.KllItemsSketch::from_bytes_with(
        trunc, @kll_sketch.decode_string_utf8,
      )
    })
    is Some(@kll_sketch.KllError::CorruptImage(_)),
  )
  let extra = FixedArray::make(single_bytes.length() + 1, b'\x00')
  for i = 0; i < single_bytes.length(); i = i + 1 {
    extra[i] = single_bytes[i]
  }
  assert_true(
    capture_err(() => {
      @kll_sketch.KllItemsSketch::from_bytes_with(
        Bytes::from_array(extra),
        @kll_sketch.decode_string_utf8,
      )
    })
    is Some(@kll_sketch.KllError::CorruptImage(_)),
  )
  // Tamper UTF-8 payload byte to invalid 0xFF
  let bad_utf8 = FixedArray::makei(single_bytes.length(), fn(i) {
    single_bytes[i]
  })
  bad_utf8[single_bytes.length() - 1] = b'\xFF'
  assert_true(
    capture_err(() => {
      @kll_sketch.KllItemsSketch::from_bytes_with(
        Bytes::from_array(bad_utf8),
        @kll_sketch.decode_string_utf8,
      )
    })
    is Some(@kll_sketch.KllError::CorruptImage(_)),
  )
}
