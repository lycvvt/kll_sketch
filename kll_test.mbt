///|
fn[T] capture_err(
  f : () -> T raise @kll_sketch.KllError,
) -> @kll_sketch.KllError? {
  try {
    let _ = f()
    None
  } catch {
    e => Some(e)
  }
}

///|
test "parameter validation for all sketch types" {
  let bad_ks = [-10, 0, 1, 7, 65536, 100000]
  for k in bad_ks {
    assert_true(
      capture_err(() => @kll_sketch.KllDoublesSketch::new(k~))
      is Some(@kll_sketch.KllError::InvalidK(_)),
    )
    assert_true(
      capture_err(() => @kll_sketch.KllFloatsSketch::new(k~))
      is Some(@kll_sketch.KllError::InvalidK(_)),
    )
    assert_true(
      capture_err(() => @kll_sketch.KllLongsSketch::new(k~))
      is Some(@kll_sketch.KllError::InvalidK(_)),
    )
  }

  let d_min = @kll_sketch.KllDoublesSketch::new(k=8)
  assert_eq(d_min.get_k(), 8)
  assert_eq(d_min.get_m(), 8)
  let d_max = @kll_sketch.KllDoublesSketch::new(k=65535)
  assert_eq(d_max.get_k(), 65535)
  let f_default = @kll_sketch.KllFloatsSketch::new()
  assert_eq(f_default.get_k(), 200)
  let l_default = @kll_sketch.KllLongsSketch::new()
  assert_eq(l_default.get_k(), 200)
}

///|
test "empty sketch behavior for doubles, floats, and longs" {
  let dsk = @kll_sketch.KllDoublesSketch::new()
  dsk.update(@double.not_a_number)
  assert_eq(dsk.is_empty(), true)
  assert_eq(dsk.is_estimation_mode(), false)
  assert_eq(dsk.get_n(), 0L)
  assert_eq(dsk.get_num_retained(), 0)
  assert_eq(dsk.get_serialized_size_bytes(), 8)
  assert_true(capture_err(() => dsk.get_min_item()) is Some(_))
  assert_true(capture_err(() => dsk.get_max_item()) is Some(_))
  assert_true(capture_err(() => dsk.get_quantile(0.5)) is Some(_))
  assert_true(capture_err(() => dsk.get_quantiles([0.5])) is Some(_))
  assert_true(capture_err(() => dsk.get_rank(0.0)) is Some(_))
  assert_true(capture_err(() => dsk.get_ranks([0.0])) is Some(_))
  assert_true(capture_err(() => dsk.get_pmf([0.0])) is Some(_))
  assert_true(capture_err(() => dsk.get_cdf([0.0])) is Some(_))

  let d_bytes = dsk.to_bytes()
  assert_eq(d_bytes.length(), 8)
  let d_rt = @kll_sketch.KllDoublesSketch::from_bytes(d_bytes)
  assert_eq(d_rt.is_empty(), true)
  assert_eq(d_rt.get_k(), 200)

  let fsk = @kll_sketch.KllFloatsSketch::new()
  fsk.update(Float::from_double(@double.not_a_number))
  assert_eq(fsk.is_empty(), true)
  assert_eq(fsk.get_serialized_size_bytes(), 8)
  assert_true(capture_err(() => fsk.get_min_item()) is Some(_))
  assert_true(capture_err(() => fsk.get_quantile(0.5)) is Some(_))
  let f_rt = @kll_sketch.KllFloatsSketch::from_bytes(fsk.to_bytes())
  assert_eq(f_rt.is_empty(), true)

  let lsk = @kll_sketch.KllLongsSketch::new()
  assert_eq(lsk.is_empty(), true)
  assert_eq(lsk.get_serialized_size_bytes(), 8)
  assert_true(capture_err(() => lsk.get_min_item()) is Some(_))
  assert_true(capture_err(() => lsk.get_quantile(0.5)) is Some(_))
  let l_rt = @kll_sketch.KllLongsSketch::from_bytes(lsk.to_bytes())
  assert_eq(l_rt.is_empty(), true)
}

///|
test "single item semantics and serde for all three types" {
  let dsk = @kll_sketch.KllDoublesSketch::new()
  dsk.update(42.5)
  assert_eq(dsk.is_empty(), false)
  assert_eq(dsk.is_estimation_mode(), false)
  assert_eq(dsk.get_n(), 1L)
  assert_eq(dsk.get_num_retained(), 1)
  assert_eq(dsk.get_min_item(), 42.5)
  assert_eq(dsk.get_max_item(), 42.5)
  assert_eq(dsk.get_rank(40.0, criteria=Exclusive), 0.0)
  assert_eq(dsk.get_rank(42.5, criteria=Exclusive), 0.0)
  assert_eq(dsk.get_rank(50.0, criteria=Exclusive), 1.0)
  assert_eq(dsk.get_rank(40.0, criteria=Inclusive), 0.0)
  assert_eq(dsk.get_rank(42.5, criteria=Inclusive), 1.0)
  assert_eq(dsk.get_rank(50.0, criteria=Inclusive), 1.0)
  assert_eq(dsk.get_quantile(0.0, criteria=Inclusive), 42.5)
  assert_eq(dsk.get_quantile(0.5, criteria=Inclusive), 42.5)
  assert_eq(dsk.get_quantile(1.0, criteria=Inclusive), 42.5)
  assert_eq(dsk.get_quantile(0.0, criteria=Exclusive), 42.5)
  assert_eq(dsk.get_quantile(0.5, criteria=Exclusive), 42.5)
  assert_eq(dsk.get_quantile(1.0, criteria=Exclusive), 42.5)

  let d_bytes = dsk.to_bytes()
  assert_eq(d_bytes.length(), 16)
  let d_rt = @kll_sketch.KllDoublesSketch::from_bytes(d_bytes)
  assert_eq(d_rt.get_n(), 1L)
  assert_eq(d_rt.get_min_item(), 42.5)
  assert_eq(d_rt.get_max_item(), 42.5)

  let fsk = @kll_sketch.KllFloatsSketch::new()
  fsk.update((3.5 : Float))
  let f_bytes = fsk.to_bytes()
  assert_eq(f_bytes.length(), 12)
  let f_rt = @kll_sketch.KllFloatsSketch::from_bytes(f_bytes)
  assert_eq(f_rt.get_n(), 1L)
  assert_eq(f_rt.get_min_item(), (3.5 : Float))
  assert_eq(f_rt.get_rank((3.5 : Float), criteria=Inclusive), 1.0)
  assert_eq(f_rt.get_rank((3.5 : Float), criteria=Exclusive), 0.0)

  let lsk = @kll_sketch.KllLongsSketch::new()
  lsk.update(-999999999999L)
  let l_bytes = lsk.to_bytes()
  assert_eq(l_bytes.length(), 16)
  let l_rt = @kll_sketch.KllLongsSketch::from_bytes(l_bytes)
  assert_eq(l_rt.get_n(), 1L)
  assert_eq(l_rt.get_min_item(), -999999999999L)
  assert_eq(l_rt.get_max_item(), -999999999999L)
}

///|
test "exact mode inclusive and exclusive criteria match DataSketches" {
  let sk = @kll_sketch.KllDoublesSketch::new(k=20)
  for i = 1; i <= 10; i = i + 1 {
    sk.update(i.to_double())
  }
  assert_eq(sk.get_n(), 10L)
  assert_eq(sk.get_num_retained(), 10)
  assert_eq(sk.is_estimation_mode(), false)

  for i = 1; i <= 10; i = i + 1 {
    let v = i.to_double()
    assert_eq(sk.get_rank(v, criteria=Exclusive), (i - 1).to_double() / 10.0)
    assert_eq(sk.get_rank(v, criteria=Inclusive), i.to_double() / 10.0)
  }

  let ranks = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
  let q_inc = sk.get_quantiles(ranks, criteria=Inclusive)
  let q_exc = sk.get_quantiles(ranks, criteria=Exclusive)
  for i = 0; i <= 10; i = i + 1 {
    let r = i.to_double() / 10.0
    assert_eq(sk.get_quantile(r, criteria=Inclusive), q_inc[i])
    assert_eq(sk.get_quantile(r, criteria=Exclusive), q_exc[i])
    let expected_inc = if i == 0 { 1.0 } else { i.to_double() }
    let expected_exc = if i == 10 { 10.0 } else { (i + 1).to_double() }
    assert_eq(q_inc[i], expected_inc)
    assert_eq(q_exc[i], expected_exc)
  }

  assert_eq(sk.get_cdf([]), [1.0])
  assert_eq(sk.get_pmf([]), [1.0])
}

///|
test "floating point edge cases: NaN, -0.0/+0.0, and infinities" {
  let dsk = @kll_sketch.KllDoublesSketch::new(k=20)
  let neg_zero = -0.0
  let pos_zero = 0.0
  let neg_inf = -1.0 / 0.0
  let pos_inf = 1.0 / 0.0

  dsk.update(@double.not_a_number)
  dsk.update(pos_zero)
  dsk.update(neg_zero)
  dsk.update(@double.not_a_number)
  assert_eq(dsk.get_n(), 2L)
  assert_eq(dsk.get_min_item().reinterpret_as_uint64(), 0x8000000000000000UL)
  assert_eq(dsk.get_max_item().reinterpret_as_uint64(), 0UL)

  dsk.update(neg_inf)
  dsk.update(pos_inf)
  assert_eq(dsk.get_n(), 4L)
  assert_eq(dsk.get_min_item(), neg_inf)
  assert_eq(dsk.get_max_item(), pos_inf)
  assert_eq(dsk.get_rank(neg_inf, criteria=Inclusive), 0.25)
  assert_eq(dsk.get_rank(0.0, criteria=Inclusive), 0.75)
  assert_eq(dsk.get_rank(pos_inf, criteria=Inclusive), 1.0)

  let rt = @kll_sketch.KllDoublesSketch::from_bytes(dsk.to_bytes())
  assert_eq(rt.get_min_item(), neg_inf)
  assert_eq(rt.get_max_item(), pos_inf)
  assert_eq(rt.get_n(), 4L)

  let fsk = @kll_sketch.KllFloatsSketch::new(k=20)
  let f_neg_zero = Float::reinterpret_from_uint(0x80000000U)
  let f_pos_zero : Float = 0.0
  let f_neg_inf = Float::from_double(neg_inf)
  let f_pos_inf = Float::from_double(pos_inf)
  fsk.update(f_pos_zero)
  fsk.update(f_neg_zero)
  assert_eq(fsk.get_min_item().reinterpret_as_uint(), 0x80000000U)
  assert_eq(fsk.get_max_item().reinterpret_as_uint(), 0U)
  fsk.update(f_neg_inf)
  fsk.update(f_pos_inf)
  let f_rt = @kll_sketch.KllFloatsSketch::from_bytes(fsk.to_bytes())
  assert_eq(f_rt.get_min_item(), f_neg_inf)
  assert_eq(f_rt.get_max_item(), f_pos_inf)
}

///|
test "Int64 extreme values and ordering" {
  let sk = @kll_sketch.KllLongsSketch::new(k=20)
  sk.update(@int64.MAX_VALUE)
  sk.update(@int64.MIN_VALUE)
  sk.update(0L)
  sk.update(-1L)
  sk.update(1L)
  assert_eq(sk.get_n(), 5L)
  assert_eq(sk.get_min_item(), @int64.MIN_VALUE)
  assert_eq(sk.get_max_item(), @int64.MAX_VALUE)
  assert_eq(sk.get_quantile(0.0), @int64.MIN_VALUE)
  assert_eq(sk.get_quantile(0.5), 0L)
  assert_eq(sk.get_quantile(1.0), @int64.MAX_VALUE)

  let rt = @kll_sketch.KllLongsSketch::from_bytes(sk.to_bytes())
  assert_eq(rt.get_min_item(), @int64.MIN_VALUE)
  assert_eq(rt.get_max_item(), @int64.MAX_VALUE)
  assert_eq(rt.get_quantile(0.5), 0L)
}

///|
test "estimation mode accuracy and CDF/PMF consistency for doubles, floats, longs" {
  let n = 50000
  let dsk = @kll_sketch.KllDoublesSketch::new(k=200)
  let fsk = @kll_sketch.KllFloatsSketch::new(k=200)
  let lsk = @kll_sketch.KllLongsSketch::new(k=200)
  for i = 0; i < n; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }

  assert_eq(dsk.is_estimation_mode(), true)
  assert_eq(fsk.is_estimation_mode(), true)
  assert_eq(lsk.is_estimation_mode(), true)
  assert_eq(dsk.get_n(), n.to_int64())
  assert_eq(dsk.get_min_item(), 0.0)
  assert_eq(dsk.get_max_item(), (n - 1).to_double())
  assert_eq(fsk.get_min_item(), (0.0 : Float))
  assert_eq(fsk.get_max_item(), Float::from_int(n - 1))
  assert_eq(lsk.get_min_item(), 0L)
  assert_eq(lsk.get_max_item(), (n - 1).to_int64())

  let eps = dsk.get_normalized_rank_error(false)
  let pmf_eps = dsk.get_normalized_rank_error(true)
  assert_true(eps > 0.01 && eps < 0.02)
  assert_true(pmf_eps > eps)

  for step = 0; step <= 100; step = step + 1 {
    let idx = step * (n / 100)
    let v = if idx >= n { n - 1 } else { idx }
    let true_rank = (v + 1).to_double() / n.to_double()
    let dr = dsk.get_rank(v.to_double())
    let fr = fsk.get_rank(Float::from_int(v))
    let lr = lsk.get_rank(v.to_int64())
    assert_true((dr - true_rank).abs() <= eps)
    assert_true((fr - true_rank).abs() <= eps)
    assert_true((lr - true_rank).abs() <= eps)
  }

  let mut prev_q = -1.0
  for step = 0; step <= 100; step = step + 1 {
    let r = step.to_double() / 100.0
    let q = dsk.get_quantile(r)
    assert_true(q >= prev_q)
    prev_q = q
    let lo = dsk.get_quantile_lower_bound(r)
    let hi = dsk.get_quantile_upper_bound(r)
    assert_true(lo <= q && q <= hi)
  }

  let splits = [10000.0, 20000.0, 30000.0, 40000.0]
  let cdf = dsk.get_cdf(splits)
  let pmf = dsk.get_pmf(splits)
  assert_eq(cdf.length(), 5)
  assert_eq(pmf.length(), 5)
  assert_eq(cdf[4], 1.0)
  let mut sum_pmf = 0.0
  for i = 0; i < 5; i = i + 1 {
    sum_pmf = sum_pmf + pmf[i]
    assert_true((sum_pmf - cdf[i]).abs() < 1.0e-12)
    assert_true((pmf[i] - 0.2).abs() <= pmf_eps)
  }
  assert_true((sum_pmf - 1.0).abs() < 1.0e-12)

  let d_rt = @kll_sketch.KllDoublesSketch::from_bytes(dsk.to_bytes())
  assert_eq(d_rt.get_n(), dsk.get_n())
  assert_eq(d_rt.get_num_retained(), dsk.get_num_retained())
  assert_eq(d_rt.get_quantile(0.5), dsk.get_quantile(0.5))
  assert_eq(d_rt.get_rank(25000.0), dsk.get_rank(25000.0))

  let f_rt = @kll_sketch.KllFloatsSketch::from_bytes(fsk.to_bytes())
  assert_eq(f_rt.get_n(), fsk.get_n())
  assert_eq(f_rt.get_quantile(0.5), fsk.get_quantile(0.5))

  let l_rt = @kll_sketch.KllLongsSketch::from_bytes(lsk.to_bytes())
  assert_eq(l_rt.get_n(), lsk.get_n())
  assert_eq(l_rt.get_quantile(0.5), lsk.get_quantile(0.5))
}

///|
test "all-equal, ascending, and descending streams" {
  let eq_sk = @kll_sketch.KllDoublesSketch::new(k=50)
  for i = 0; i < 5000; i = i + 1 {
    eq_sk.update(7.0)
  }
  assert_eq(eq_sk.get_n(), 5000L)
  assert_eq(eq_sk.get_min_item(), 7.0)
  assert_eq(eq_sk.get_max_item(), 7.0)
  assert_eq(eq_sk.get_quantile(0.5), 7.0)
  assert_eq(eq_sk.get_rank(7.0, criteria=Inclusive), 1.0)
  assert_eq(eq_sk.get_rank(7.0, criteria=Exclusive), 0.0)

  let desc_sk = @kll_sketch.KllLongsSketch::new(k=100)
  for i = 9999; i >= 0; i = i - 1 {
    desc_sk.update(i.to_int64())
  }
  assert_eq(desc_sk.get_n(), 10000L)
  assert_eq(desc_sk.get_min_item(), 0L)
  assert_eq(desc_sk.get_max_item(), 9999L)
  let eps = desc_sk.get_normalized_rank_error(false)
  let r_mid = desc_sk.get_rank(5000L)
  assert_true((r_mid - 0.5).abs() <= eps)
}

///|
test "merge scenarios: equal k, different k, empty, single, immutability, self-merge" {
  let s1 = @kll_sketch.KllDoublesSketch::new(k=100)
  s1.update(1.0)
  assert_true(
    capture_err(() => s1.merge(s1)) is Some(@kll_sketch.KllError::SelfMerge),
  )

  let fs1 = @kll_sketch.KllFloatsSketch::new(k=100)
  assert_true(
    capture_err(() => fs1.merge(fs1)) is Some(@kll_sketch.KllError::SelfMerge),
  )

  let ls1 = @kll_sketch.KllLongsSketch::new(k=100)
  assert_true(
    capture_err(() => ls1.merge(ls1)) is Some(@kll_sketch.KllError::SelfMerge),
  )

  let e1 = @kll_sketch.KllDoublesSketch::new(k=100)
  let e2 = @kll_sketch.KllDoublesSketch::new(k=200)
  e1.merge(e2)
  assert_eq(e1.is_empty(), true)

  let single = @kll_sketch.KllDoublesSketch::new(k=200)
  single.update(99.0)
  let single_before = single.to_bytes()
  e1.merge(single)
  assert_eq(e1.get_n(), 1L)
  assert_eq(e1.get_min_item(), 99.0)
  assert_eq(single.to_bytes(), single_before)

  e1.merge(e2)
  assert_eq(e1.get_n(), 1L)

  let big_k = @kll_sketch.KllDoublesSketch::new(k=400)
  let small_k = @kll_sketch.KllDoublesSketch::new(k=100)
  for i = 0; i < 5000; i = i + 1 {
    big_k.update(i.to_double())
    small_k.update((5000 + i).to_double())
  }
  let small_k_snapshot = small_k.to_bytes()
  big_k.merge(small_k)
  assert_eq(small_k.to_bytes(), small_k_snapshot)
  assert_eq(big_k.get_n(), 10000L)
  assert_eq(big_k.get_k(), 400)
  assert_eq(big_k.get_min_k(), 100)
  assert_eq(big_k.get_min_item(), 0.0)
  assert_eq(big_k.get_max_item(), 9999.0)
  let eps = big_k.get_normalized_rank_error(false)
  assert_true((big_k.get_rank(5000.0) - 0.5).abs() <= eps)

  let tiny = @kll_sketch.KllLongsSketch::new(k=100)
  tiny.update(-10L)
  let large = @kll_sketch.KllLongsSketch::new(k=200)
  for i = 0; i < 4000; i = i + 1 {
    large.update(i.to_int64())
  }
  let large_snapshot = large.to_bytes()
  tiny.merge(large)
  assert_eq(large.to_bytes(), large_snapshot)
  assert_eq(tiny.get_n(), 4001L)
  assert_eq(tiny.get_min_item(), -10L)
  assert_eq(tiny.get_max_item(), 3999L)
  assert_eq(tiny.get_min_k(), 100)

  let fa = @kll_sketch.KllFloatsSketch::new(k=150)
  let fb = @kll_sketch.KllFloatsSketch::new(k=150)
  for i = 0; i < 3000; i = i + 1 {
    fa.update(Float::from_int(i))
    fb.update(Float::from_int(3000 + i))
  }
  fa.merge(fb)
  assert_eq(fa.get_n(), 6000L)
  assert_eq(fa.get_min_item(), (0.0 : Float))
  assert_eq(fa.get_max_item(), (5999.0 : Float))
}

///|
test "weighted updates, reset, helper functions, and summary" {
  let sk = @kll_sketch.KllDoublesSketch::new(k=200)
  sk.update_weighted(10.0, 1000L)
  sk.update_weighted(20.0, 1000L)
  assert_eq(sk.get_n(), 2000L)
  assert_eq(sk.get_min_item(), 10.0)
  assert_eq(sk.get_max_item(), 20.0)
  assert_eq(sk.get_rank(10.0, criteria=Inclusive), 0.5)
  assert_eq(sk.get_rank(10.0, criteria=Exclusive), 0.0)

  let s = sk.summary(with_levels=true)
  assert_true(s.contains("KllDoublesSketch Summary"))
  assert_true(s.contains("KLL Levels Array"))

  sk.reset()
  assert_eq(sk.is_empty(), true)
  assert_eq(sk.get_n(), 0L)
  assert_eq(sk.get_k(), 200)
  assert_eq(sk.get_min_k(), 200)

  let eps = @kll_sketch.get_normalized_rank_error(200, false)
  let k_est = @kll_sketch.get_k_from_epsilon(eps, false)
  assert_eq(k_est, 200)
  let pmf_eps = @kll_sketch.get_normalized_rank_error(200, true)
  let k_pmf_est = @kll_sketch.get_k_from_epsilon(pmf_eps, true)
  assert_eq(k_pmf_est, 200)
}

///|
test "batch vector update_all and update_slice for all sketch types" {
  let dsk = @kll_sketch.KllDoublesSketch::new(k=100)
  let d_arr = Array::makei(2000, fn(i) { i.to_double() })
  dsk.update_all(d_arr)
  assert_eq(dsk.get_n(), 2000L)
  assert_eq(dsk.get_min_item(), 0.0)
  assert_eq(dsk.get_max_item(), 1999.0)
  let eps = dsk.get_normalized_rank_error(false)
  assert_true((dsk.get_rank(1000.0) - 0.5).abs() <= eps)

  // Slice with NaNs uses fallback path and ignores NaNs
  let d_nan = @kll_sketch.KllDoublesSketch::new(k=20)
  d_nan.update_slice(
    [1.0, @double.not_a_number, 2.0, 3.0, @double.not_a_number],
    1,
    3,
  )
  assert_eq(d_nan.get_n(), 2L)
  assert_eq(d_nan.get_min_item(), 2.0)
  assert_eq(d_nan.get_max_item(), 3.0)
  // Out-of-bounds slice raises InvalidArgument
  assert_true(
    capture_err(() => d_nan.update_slice([1.0, 2.0], 1, 5))
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )

  let fsk = @kll_sketch.KllFloatsSketch::new(k=100)
  let f_arr = Array::makei(1500, fn(i) { Float::from_int(i) })
  fsk.update_all(f_arr)
  assert_eq(fsk.get_n(), 1500L)
  assert_eq(fsk.get_min_item(), (0.0 : Float))
  assert_eq(fsk.get_max_item(), (1499.0 : Float))

  let lsk = @kll_sketch.KllLongsSketch::new(k=100)
  let l_arr = Array::makei(1500, fn(i) { i.to_int64() })
  lsk.update_all(l_arr)
  assert_eq(lsk.get_n(), 1500L)
  assert_eq(lsk.get_min_item(), 0L)
  assert_eq(lsk.get_max_item(), 1499L)
  lsk.update_slice(l_arr, 0, 0)
  assert_eq(lsk.get_n(), 1500L)
}

///|
test "iter_weighted and get_sorted_view invariants for all sketch types" {
  let empty_d = @kll_sketch.KllDoublesSketch::new()
  assert_eq(empty_d.iter_weighted().length(), 0)
  assert_true(
    capture_err(() => empty_d.get_sorted_view())
    is Some(@kll_sketch.KllError::EmptySketch(_)),
  )

  let dsk = @kll_sketch.KllDoublesSketch::new(k=100)
  let fsk = @kll_sketch.KllFloatsSketch::new(k=100)
  let lsk = @kll_sketch.KllLongsSketch::new(k=100)
  for i = 1; i <= 3000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }

  let mut d_weight = 0L
  let d_pairs = dsk.iter_weighted()
  assert_eq(d_pairs.length(), dsk.get_num_retained())
  for pair in d_pairs {
    let (v, w) = pair
    assert_true(v >= 1.0 && v <= 3000.0)
    assert_true(w >= 1L)
    d_weight = d_weight + w
  }
  assert_eq(d_weight, 3000L)

  let (dq, dw) = dsk.get_sorted_view()
  assert_eq(dq.length(), dw.length())
  assert_eq(dq[0], 1.0)
  assert_eq(dq[dq.length() - 1], 3000.0)
  assert_eq(dw[dw.length() - 1], 3000L)
  for i = 1; i < dq.length(); i = i + 1 {
    assert_true(dq[i - 1] <= dq[i])
    assert_true(dw[i - 1] < dw[i])
  }

  let mut f_weight = 0L
  for pair in fsk.iter_weighted() {
    f_weight = f_weight + pair.1
  }
  assert_eq(f_weight, 3000L)
  let (fq, fw) = fsk.get_sorted_view()
  assert_eq(fq[0], (1.0 : Float))
  assert_eq(fw[fw.length() - 1], 3000L)

  let mut l_weight = 0L
  for pair in lsk.iter_weighted() {
    l_weight = l_weight + pair.1
  }
  assert_eq(l_weight, 3000L)
  let (lq, lw) = lsk.get_sorted_view()
  assert_eq(lq[0], 1L)
  assert_eq(lq[lq.length() - 1], 3000L)
  assert_eq(lw[lw.length() - 1], 3000L)
}

///|
test "max_serialized_size_bytes upper bound and deep copy isolation" {
  assert_eq(@kll_sketch.KllDoublesSketch::max_serialized_size_bytes(200, 0L), 8)
  assert_eq(
    @kll_sketch.KllDoublesSketch::max_serialized_size_bytes(200, 1L),
    16,
  )
  assert_eq(@kll_sketch.KllFloatsSketch::max_serialized_size_bytes(200, 1L), 12)
  assert_eq(@kll_sketch.KllLongsSketch::max_serialized_size_bytes(200, 1L), 16)
  assert_true(
    capture_err(() => {
      @kll_sketch.KllDoublesSketch::max_serialized_size_bytes(200, -1L)
    })
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )

  let dsk = @kll_sketch.KllDoublesSketch::new(k=200)
  let fsk = @kll_sketch.KllFloatsSketch::new(k=200)
  let lsk = @kll_sketch.KllLongsSketch::new(k=200)
  for i = 1; i <= 10000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  assert_true(
    dsk.get_serialized_size_bytes() <=
    @kll_sketch.KllDoublesSketch::max_serialized_size_bytes(200, 10000L),
  )
  assert_true(
    fsk.get_serialized_size_bytes() <=
    @kll_sketch.KllFloatsSketch::max_serialized_size_bytes(200, 10000L),
  )
  assert_true(
    lsk.get_serialized_size_bytes() <=
    @kll_sketch.KllLongsSketch::max_serialized_size_bytes(200, 10000L),
  )

  // Deep copy isolation
  let d_clone = dsk.copy()
  assert_eq(d_clone.to_bytes(), dsk.to_bytes())
  d_clone.update(999999.0)
  assert_eq(dsk.get_n(), 10000L)
  assert_eq(dsk.get_max_item(), 10000.0)
  assert_eq(d_clone.get_n(), 10001L)
  assert_eq(d_clone.get_max_item(), 999999.0)

  let f_clone = fsk.copy()
  f_clone.reset()
  assert_eq(fsk.get_n(), 10000L)
  assert_eq(f_clone.is_empty(), true)

  let l_clone = lsk.copy()
  l_clone.update(-100L)
  assert_eq(lsk.get_min_item(), 1L)
  assert_eq(l_clone.get_min_item(), -100L)
}

///|
test "seeded constructors reproducibility and equally_spaced_ranks" {
  let ranks = @kll_sketch.equally_spaced_ranks(4)
  assert_eq(ranks, [0.0, 0.25, 0.5, 0.75, 1.0])
  assert_true(
    capture_err(() => @kll_sketch.equally_spaced_ranks(0))
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )

  let a = @kll_sketch.KllDoublesSketch::new_with_seed(k=100, 123456789UL)
  let b = @kll_sketch.KllDoublesSketch::new_with_seed(k=100, 123456789UL)
  let c = @kll_sketch.KllDoublesSketch::new_with_seed(k=100, 987654321UL)
  for i = 0; i < 4000; i = i + 1 {
    let v = i.to_double()
    a.update(v)
    b.update(v)
    c.update(v)
  }
  assert_eq(a.to_bytes(), b.to_bytes())
  let qs = a.get_quantiles(ranks)
  assert_eq(qs.length(), 5)
  assert_eq(qs[0], 0.0)
  assert_eq(qs[4], 3999.0)
  let eps = c.get_normalized_rank_error(false)
  assert_true((c.get_rank(2000.0) - 0.5).abs() <= eps)

  let f0 = @kll_sketch.KllFloatsSketch::new_with_seed(k=64, 0UL)
  let l0 = @kll_sketch.KllLongsSketch::new_with_seed(k=64, 0UL)
  for i = 0; i < 500; i = i + 1 {
    f0.update(Float::from_int(i))
    l0.update(i.to_int64())
  }
  assert_eq(f0.get_n(), 500L)
  assert_eq(l0.get_n(), 500L)
}

///|
test "stress: minimum k=8 deep compaction across all three sketch types" {
  let n = 20000
  let dsk = @kll_sketch.KllDoublesSketch::new(k=8)
  let fsk = @kll_sketch.KllFloatsSketch::new(k=8)
  let lsk = @kll_sketch.KllLongsSketch::new(k=8)
  for i = 0; i < n; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }

  assert_true(dsk.get_num_levels() >= 10)
  assert_eq(dsk.get_n(), n.to_int64())
  assert_eq(dsk.get_min_item(), 0.0)
  assert_eq(dsk.get_max_item(), (n - 1).to_double())
  assert_true(
    dsk.get_serialized_size_bytes() <=
    @kll_sketch.KllDoublesSketch::max_serialized_size_bytes(8, n.to_int64()),
  )

  let mut d_sum = 0L
  for p in dsk.iter_weighted() {
    d_sum = d_sum + p.1
  }
  assert_eq(d_sum, n.to_int64())

  let d_rt = @kll_sketch.KllDoublesSketch::from_bytes(dsk.to_bytes())
  assert_eq(d_rt.get_n(), dsk.get_n())
  assert_eq(d_rt.get_num_levels(), dsk.get_num_levels())
  assert_eq(d_rt.get_quantile(0.5), dsk.get_quantile(0.5))

  let f_rt = @kll_sketch.KllFloatsSketch::from_bytes(fsk.to_bytes())
  assert_eq(f_rt.get_n(), n.to_int64())
  assert_eq(f_rt.get_min_item(), (0.0 : Float))
  assert_eq(f_rt.get_max_item(), Float::from_int(n - 1))

  let l_rt = @kll_sketch.KllLongsSketch::from_bytes(lsk.to_bytes())
  assert_eq(l_rt.get_n(), n.to_int64())
  assert_eq(l_rt.get_min_item(), 0L)
  assert_eq(l_rt.get_max_item(), (n - 1).to_int64())
}

///|
test "stress: 8-shard chained merge with heterogeneous k values" {
  let ks = [200, 128, 64, 32, 16, 8, 100, 400]
  let acc = @kll_sketch.KllDoublesSketch::new(k=200)
  let mut total_n = 0L
  let mut idx = 0
  for k in ks {
    let shard = @kll_sketch.KllDoublesSketch::new(k~)
    let count = 1500
    for j = 0; j < count; j = j + 1 {
      shard.update((idx * count + j).to_double())
    }
    let before = shard.to_bytes()
    acc.merge(shard)
    assert_eq(shard.to_bytes(), before)
    total_n = total_n + count.to_int64()
    idx = idx + 1
  }
  assert_eq(acc.get_n(), total_n)
  assert_eq(acc.get_k(), 200)
  assert_eq(acc.get_min_k(), 8)
  assert_eq(acc.get_min_item(), 0.0)
  assert_eq(acc.get_max_item(), (total_n - 1L).to_double())
  let mut w_sum = 0L
  for p in acc.iter_weighted() {
    w_sum = w_sum + p.1
  }
  assert_eq(w_sum, total_n)

  let rt = @kll_sketch.KllDoublesSketch::from_bytes(acc.to_bytes())
  assert_eq(rt.get_n(), total_n)
  assert_eq(rt.get_min_k(), 8)
  assert_eq(rt.get_quantile(0.5), acc.get_quantile(0.5))
}

///|
test "get_partition_boundaries for doubles, floats, and longs" {
  let empty = @kll_sketch.KllDoublesSketch::new()
  assert_true(
    capture_err(() => empty.get_partition_boundaries(4))
    is Some(@kll_sketch.KllError::EmptySketch(_)),
  )

  let dsk = @kll_sketch.KllDoublesSketch::new(k=200)
  let fsk = @kll_sketch.KllFloatsSketch::new(k=200)
  let lsk = @kll_sketch.KllLongsSketch::new(k=200)
  for i = 1; i <= 4000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  assert_true(
    capture_err(() => dsk.get_partition_boundaries(0))
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )

  let dpb = dsk.get_partition_boundaries(4)
  assert_eq(dpb.num_partitions, 4)
  assert_eq(dpb.boundaries.length(), 5)
  assert_eq(dpb.boundaries[0], 1.0)
  assert_eq(dpb.boundaries[4], 4000.0)
  assert_eq(dpb.nat_ranks, [0L, 1000L, 2000L, 3000L, 4000L])
  assert_eq(dpb.num_delta_items, [1000L, 1000L, 1000L, 1000L])
  for i = 1; i < dpb.boundaries.length(); i = i + 1 {
    assert_true(dpb.boundaries[i - 1] <= dpb.boundaries[i])
  }

  let fpb = fsk.get_partition_boundaries(4, criteria=Exclusive)
  assert_eq(fpb.boundaries[0], (1.0 : Float))
  assert_eq(fpb.boundaries[4], (4000.0 : Float))

  let lpb = lsk.get_partition_boundaries(4)
  assert_eq(lpb.boundaries[0], 1L)
  assert_eq(lpb.boundaries[4], 4000L)
  assert_eq(lpb.num_delta_items, [1000L, 1000L, 1000L, 1000L])
}

///|
test "merge_all and down_sample for doubles, floats, and longs" {
  let s1 = @kll_sketch.KllDoublesSketch::new(k=400)
  let s2 = @kll_sketch.KllDoublesSketch::new(k=400)
  let s3 = @kll_sketch.KllDoublesSketch::new(k=400)
  for i = 0; i < 2000; i = i + 1 {
    s1.update(i.to_double())
    s2.update((2000 + i).to_double())
    s3.update((4000 + i).to_double())
  }
  let merged = @kll_sketch.KllDoublesSketch::new(k=400)
  merged.merge_all([s1, s2, s3])
  assert_eq(merged.get_n(), 6000L)
  assert_eq(merged.get_min_item(), 0.0)
  assert_eq(merged.get_max_item(), 5999.0)

  // Downsample k=400 -> k=100 shrinks serialized size while preserving n, min, max, and accuracy
  let compact = merged.down_sample(100)
  assert_eq(compact.get_k(), 100)
  assert_eq(compact.get_n(), 6000L)
  assert_eq(compact.get_min_item(), 0.0)
  assert_eq(compact.get_max_item(), 5999.0)
  assert_true(
    compact.get_serialized_size_bytes() < merged.get_serialized_size_bytes(),
  )
  let eps = compact.get_normalized_rank_error(false)
  assert_true((compact.get_rank(3000.0) - 0.5).abs() <= eps)
  // Upsampling rejected
  assert_true(
    capture_err(() => compact.down_sample(200))
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )

  let fsk = @kll_sketch.KllFloatsSketch::new(k=200)
  for i = 1; i <= 2000; i = i + 1 {
    fsk.update(Float::from_int(i))
  }
  let f_down = fsk.down_sample(50)
  assert_eq(f_down.get_k(), 50)
  assert_eq(f_down.get_n(), 2000L)
  assert_true(
    f_down.get_serialized_size_bytes() < fsk.get_serialized_size_bytes(),
  )

  let lsk = @kll_sketch.KllLongsSketch::new(k=200)
  for i = 1; i <= 2000; i = i + 1 {
    lsk.update(i.to_int64())
  }
  let l_down = lsk.down_sample(50)
  assert_eq(l_down.get_k(), 50)
  assert_eq(l_down.get_n(), 2000L)
  assert_true(
    l_down.get_serialized_size_bytes() < lsk.get_serialized_size_bytes(),
  )
}

///|
test "evenly_spaced helpers and get_median / get_percentile shorthands" {
  let lin_d = @kll_sketch.evenly_spaced_doubles(0.0, 10.0, 5)
  assert_eq(lin_d, [0.0, 2.5, 5.0, 7.5, 10.0])
  let lin_f = @kll_sketch.evenly_spaced_floats((0.0 : Float), (4.0 : Float), 3)
  assert_eq(lin_f, [(0.0 : Float), (2.0 : Float), (4.0 : Float)])
  let log_d = @kll_sketch.evenly_log_spaced(1.0, 1000.0, 4)
  assert_eq(log_d.length(), 4)
  assert_eq(log_d[0], 1.0)
  assert_true((log_d[1] - 10.0).abs() < 1.0e-9)
  assert_true((log_d[2] - 100.0).abs() < 1.0e-9)
  assert_eq(log_d[3], 1000.0)

  assert_true(
    capture_err(() => @kll_sketch.evenly_spaced_doubles(0.0, 1.0, 1))
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )
  assert_true(
    capture_err(() => @kll_sketch.evenly_log_spaced(0.0, 100.0, 3))
    is Some(@kll_sketch.KllError::InvalidArgument(_)),
  )

  let dsk = @kll_sketch.KllDoublesSketch::new(k=200)
  let fsk = @kll_sketch.KllFloatsSketch::new(k=200)
  let lsk = @kll_sketch.KllLongsSketch::new(k=200)
  for i = 1; i <= 1000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  assert_eq(dsk.get_median(), dsk.get_quantile(0.5))
  assert_eq(dsk.get_percentile(99.0), dsk.get_quantile(0.99))
  assert_eq(fsk.get_median(), fsk.get_quantile(0.5))
  assert_eq(fsk.get_percentile(95.0), fsk.get_quantile(0.95))
  assert_eq(lsk.get_median(), lsk.get_quantile(0.5))
  assert_eq(lsk.get_percentile(50.0), lsk.get_quantile(0.5))

  assert_true(
    capture_err(() => dsk.get_percentile(-1.0))
    is Some(@kll_sketch.KllError::InvalidRank(_)),
  )
  assert_true(
    capture_err(() => dsk.get_percentile(100.1))
    is Some(@kll_sketch.KllError::InvalidRank(_)),
  )
}
