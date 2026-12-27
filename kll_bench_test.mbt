///|
test "bench: KllDoublesSketch update 10k items (k=200)" (b : @bench.T) {
  b.bench(fn() {
    let sk = try! @kll_sketch.KllDoublesSketch::new(k=200)
    for i = 0; i < 10000; i = i + 1 {
      sk.update(i.to_double())
    }
    b.keep(sk.get_num_retained())
  })
}

///|
test "bench: KllDoublesSketch update_all 10k items (k=200)" (b : @bench.T) {
  let data = Array::makei(10000, fn(i) { i.to_double() })
  b.bench(fn() {
    let sk = try! @kll_sketch.KllDoublesSketch::new(k=200)
    try! sk.update_all(data)
    b.keep(sk.get_num_retained())
  })
}

///|
test "bench: KllLongsSketch update 10k items (k=200)" (b : @bench.T) {
  b.bench(fn() {
    let sk = try! @kll_sketch.KllLongsSketch::new(k=200)
    for i = 0; i < 10000; i = i + 1 {
      sk.update(i.to_int64())
    }
    b.keep(sk.get_num_retained())
  })
}

///|
test "bench: KllItemsSketch[String] update 5k items (k=200)" (b : @bench.T) {
  let data = Array::makei(5000, fn(i) { "key_" + (10000 + i).to_string() })
  b.bench(fn() {
    let sk : @kll_sketch.KllItemsSketch[String] = try! @kll_sketch.KllItemsSketch::new(
      k=200,
    )
    try! sk.update_all(data)
    b.keep(sk.get_num_retained())
  })
}

///|
test "bench: KllDoublesSketch merge two 10k sketches (k=200)" (b : @bench.T) {
  let s1 = try! @kll_sketch.KllDoublesSketch::new(k=200)
  let s2 = try! @kll_sketch.KllDoublesSketch::new(k=200)
  for i = 0; i < 10000; i = i + 1 {
    s1.update(i.to_double())
    s2.update((10000 + i).to_double())
  }
  b.bench(fn() {
    let target = s1.copy()
    try! target.merge(s2)
    b.keep(target.get_n())
  })
}

///|
test "bench: KllDoublesSketch compact SerDe round-trip (n=10k, k=200)" (
  b : @bench.T,
) {
  let sk = try! @kll_sketch.KllDoublesSketch::new(k=200)
  for i = 0; i < 10000; i = i + 1 {
    sk.update(i.to_double())
  }
  b.bench(fn() {
    let bytes = sk.to_bytes()
    let rt = try! @kll_sketch.KllDoublesSketch::from_bytes(bytes)
    b.keep(rt.get_n())
  })
}

///|
test "bench: KllDoublesSketch get_quantiles (5 percentiles, cached sorted view)" (
  b : @bench.T,
) {
  let sk = try! @kll_sketch.KllDoublesSketch::new(k=200)
  for i = 0; i < 10000; i = i + 1 {
    sk.update(i.to_double())
  }
  let _ = try! sk.get_quantile(0.5)
  let ranks = [0.5, 0.9, 0.95, 0.99, 0.999]
  b.bench(fn() {
    let qs = try! sk.get_quantiles(ranks)
    b.keep(qs[4])
  })
}
