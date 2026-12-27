///|
fn[T] wb_capture_err(f : () -> T raise KllError) -> KllError? {
  try {
    let _ = f()
    None
  } catch {
    e => Some(e)
  }
}

///|
fn bytes_to_mut_array(b : Bytes) -> FixedArray[Byte] {
  FixedArray::makei(b.length(), fn(i) { b[i] })
}

///|
fn mut_patch_i32_le(buf : FixedArray[Byte], offset : Int32, v : Int32) -> Unit {
  buf[offset] = (v & 0xFF).to_byte()
  buf[offset + 1] = ((v >> 8) & 0xFF).to_byte()
  buf[offset + 2] = ((v >> 16) & 0xFF).to_byte()
  buf[offset + 3] = ((v >> 24) & 0xFF).to_byte()
}

///|
fn mut_patch_i64_le(buf : FixedArray[Byte], offset : Int32, v : Int64) -> Unit {
  let u = v.reinterpret_as_uint64()
  for i = 0; i < 8; i = i + 1 {
    buf[offset + i] = ((u >> (i * 8)) & 0xFFUL).to_byte()
  }
}

///|
fn mut_patch_u16_le(buf : FixedArray[Byte], offset : Int32, v : Int32) -> Unit {
  buf[offset] = (v & 0xFF).to_byte()
  buf[offset + 1] = ((v >> 8) & 0xFF).to_byte()
}

///|
fn assert_all_types_reject_corrupt(bytes : Bytes) -> Unit raise {
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(bytes))
    is Some(KllError::CorruptImage(_)),
  )
  assert_true(
    wb_capture_err(() => KllFloatsSketch::from_bytes(bytes))
    is Some(KllError::CorruptImage(_)),
  )
  assert_true(
    wb_capture_err(() => KllLongsSketch::from_bytes(bytes))
    is Some(KllError::CorruptImage(_)),
  )
}

///|
test "rejects too short, truncated, and trailing-byte images" {
  assert_all_types_reject_corrupt(Bytes::from_array([]))
  assert_all_types_reject_corrupt(Bytes::from_array([b'\x02']))
  assert_all_types_reject_corrupt(
    Bytes::from_array([
      b'\x02', b'\x01', b'\x0F', b'\x01', b'\xC8', b'\x00', b'\x08',
    ]),
  )

  let empty_d = KllDoublesSketch::new().to_bytes()
  let empty_plus1 = FixedArray::make(9, b'\x00')
  for i = 0; i < 8; i = i + 1 {
    empty_plus1[i] = empty_d[i]
  }
  assert_all_types_reject_corrupt(Bytes::from_array(empty_plus1))

  let single_d = KllDoublesSketch::new()
  single_d.update(1.0)
  let sb = single_d.to_bytes()
  let sb_short = FixedArray::makei(sb.length() - 1, fn(i) { sb[i] })
  let sb_long = FixedArray::make(sb.length() + 1, b'\x00')
  for i = 0; i < sb.length(); i = i + 1 {
    sb_long[i] = sb[i]
  }
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(sb_short))
    })
    is Some(KllError::CorruptImage(_)),
  )
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(sb_long))
    })
    is Some(KllError::CorruptImage(_)),
  )

  let dsk = KllDoublesSketch::new(k=200)
  let fsk = KllFloatsSketch::new(k=200)
  let lsk = KllLongsSketch::new(k=200)
  for i = 0; i < 1000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  let db = dsk.to_bytes()
  let fb = fsk.to_bytes()
  let lb = lsk.to_bytes()

  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(
        Bytes::from_array(FixedArray::makei(db.length() - 1, fn(i) { db[i] })),
      )
    })
    is Some(KllError::CorruptImage(_)),
  )
  assert_true(
    wb_capture_err(() => {
      KllFloatsSketch::from_bytes(
        Bytes::from_array(FixedArray::makei(fb.length() - 1, fn(i) { fb[i] })),
      )
    })
    is Some(KllError::CorruptImage(_)),
  )
  assert_true(
    wb_capture_err(() => {
      KllLongsSketch::from_bytes(
        Bytes::from_array(FixedArray::makei(lb.length() - 1, fn(i) { lb[i] })),
      )
    })
    is Some(KllError::CorruptImage(_)),
  )

  let db_extra = FixedArray::make(db.length() + 1, b'\x00')
  for i = 0; i < db.length(); i = i + 1 {
    db_extra[i] = db[i]
  }
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(db_extra))
    })
    is Some(KllError::CorruptImage(_)),
  )
}

///|
test "rejects invalid preamble fields, flags conflicts, and unsupported serVer=3" {
  let empty = KllDoublesSketch::new().to_bytes()

  for fam in [0, 14, 16, 255] {
    let buf = bytes_to_mut_array(empty)
    buf[2] = fam.to_byte()
    assert_all_types_reject_corrupt(Bytes::from_array(buf))
  }

  let bad_combos = [
    (2, 0),
    (2, 3),
    (2, 4),
    (5, 2),
    (5, 4),
    (1, 1),
    (3, 1),
    (6, 1),
  ]
  for combo in bad_combos {
    let (pre_ints, ser_ver) = combo
    let buf = bytes_to_mut_array(empty)
    buf[0] = pre_ints.to_byte()
    buf[1] = ser_ver.to_byte()
    assert_all_types_reject_corrupt(Bytes::from_array(buf))
  }

  // Truncated serVer = 3 updatable image rejected as CorruptImage
  let upd_buf = FixedArray::make(20, b'\x00')
  upd_buf[0] = b'\x05'
  upd_buf[1] = b'\x03'
  upd_buf[2] = b'\x0F'
  upd_buf[4] = b'\xC8'
  upd_buf[6] = b'\x08'
  let upd_bytes = Bytes::from_array(upd_buf)
  assert_all_types_reject_corrupt(upd_bytes)

  let no_empty_flag = bytes_to_mut_array(empty)
  no_empty_flag[3] = b'\x00'
  assert_all_types_reject_corrupt(Bytes::from_array(no_empty_flag))

  let empty_with_single = bytes_to_mut_array(empty)
  empty_with_single[3] = b'\x05'
  assert_all_types_reject_corrupt(Bytes::from_array(empty_with_single))

  let single = KllDoublesSketch::new()
  single.update(1.0)
  let single_with_empty = bytes_to_mut_array(single.to_bytes())
  single_with_empty[3] = b'\x01'
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(single_with_empty))
    })
    is Some(KllError::CorruptImage(_)),
  )

  let full = KllDoublesSketch::new()
  full.update(1.0)
  full.update(2.0)
  let full_with_empty = bytes_to_mut_array(full.to_bytes())
  full_with_empty[3] = b'\x01'
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(full_with_empty))
    })
    is Some(KllError::CorruptImage(_)),
  )

  for bad_k in [0, 1, 7] {
    let buf = bytes_to_mut_array(empty)
    mut_patch_u16_le(buf, 4, bad_k)
    assert_true(
      wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(buf)))
      is Some(KllError::InvalidK(_)),
    )
  }
  for bad_m in [0, 2, 4, 6, 7, 9, 16] {
    let buf = bytes_to_mut_array(empty)
    buf[6] = bad_m.to_byte()
    assert_true(
      wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(buf)))
      is Some(KllError::InvalidM(_)),
    )
  }
}

///|
test "corrupt levels tests mirroring upstream KllCorruptLevelsTest" {
  let dsk = KllDoublesSketch::new(k=200)
  let fsk = KllFloatsSketch::new(k=200)
  let lsk = KllLongsSketch::new(k=200)
  for i = 0; i < 1000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  assert_eq(dsk.get_num_levels(), 3)

  let db = dsk.to_bytes()
  let fb = fsk.to_bytes()
  let lb = lsk.to_bytes()

  for bad_nl in [0, 62, 64, 255] {
    let d_buf = bytes_to_mut_array(db)
    d_buf[18] = bad_nl.to_byte()
    assert_true(
      wb_capture_err(() => {
        KllDoublesSketch::from_bytes(Bytes::from_array(d_buf))
      })
      is Some(KllError::CorruptImage(_)),
    )
    let f_buf = bytes_to_mut_array(fb)
    f_buf[18] = bad_nl.to_byte()
    assert_true(
      wb_capture_err(() => KllFloatsSketch::from_bytes(Bytes::from_array(f_buf)))
      is Some(KllError::CorruptImage(_)),
    )
    let l_buf = bytes_to_mut_array(lb)
    l_buf[18] = bad_nl.to_byte()
    assert_true(
      wb_capture_err(() => KllLongsSketch::from_bytes(Bytes::from_array(l_buf)))
      is Some(KllError::CorruptImage(_)),
    )
  }

  let d_neg = bytes_to_mut_array(db)
  mut_patch_i32_le(d_neg, 20, -1)
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_neg)))
    is Some(KllError::CorruptImage(_)),
  )

  let lvl0 = db[20].to_int() |
    (db[21].to_int() << 8) |
    (db[22].to_int() << 16) |
    (db[23].to_int() << 24)
  let d_dec = bytes_to_mut_array(db)
  mut_patch_i32_le(d_dec, 24, lvl0 - 1)
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_dec)))
    is Some(KllError::CorruptImage(_)),
  )

  let lvl_trunc = Bytes::from_array(FixedArray::makei(28, fn(i) { db[i] }))
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(lvl_trunc))
    is Some(KllError::CorruptImage(_)),
  )

  let d_over = bytes_to_mut_array(db)
  mut_patch_i32_le(d_over, 28, 999999)
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_over)))
    is Some(KllError::CorruptImage(_)),
  )
}

///|
test "corrupt N tests mirroring upstream KllCorruptNTest" {
  let k = 20
  let dsk = KllDoublesSketch::new(k~)
  let fsk = KllFloatsSketch::new(k~)
  let lsk = KllLongsSketch::new(k~)
  for i = 0; i < 1000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  let db = dsk.to_bytes()
  let fb = fsk.to_bytes()
  let lb = lsk.to_bytes()
  let retained = dsk.get_num_retained().to_int64()

  let bad_ns = [
    retained - 1L,
    -1L,
    @int64.MIN_VALUE,
    999L,
    1001L,
    2000L,
    @int64.MAX_VALUE,
  ]
  for bad_n in bad_ns {
    let d_buf = bytes_to_mut_array(db)
    mut_patch_i64_le(d_buf, 8, bad_n)
    assert_true(
      wb_capture_err(() => {
        KllDoublesSketch::from_bytes(Bytes::from_array(d_buf))
      })
      is Some(KllError::CorruptImage(_)),
    )

    let f_buf = bytes_to_mut_array(fb)
    mut_patch_i64_le(f_buf, 8, bad_n)
    assert_true(
      wb_capture_err(() => KllFloatsSketch::from_bytes(Bytes::from_array(f_buf)))
      is Some(KllError::CorruptImage(_)),
    )

    let l_buf = bytes_to_mut_array(lb)
    mut_patch_i64_le(l_buf, 8, bad_n)
    assert_true(
      wb_capture_err(() => KllLongsSketch::from_bytes(Bytes::from_array(l_buf)))
      is Some(KllError::CorruptImage(_)),
    )
  }

  let small_sk = KllDoublesSketch::new(k~)
  for i = 0; i < 10; i = i + 1 {
    small_sk.update(i.to_double())
  }
  let base_bytes = small_sk.to_bytes()
  let zero_items = FixedArray::makei(40, fn(i) { base_bytes[i] })
  mut_patch_i32_le(zero_items, 20, k)
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(zero_items))
    })
    is Some(KllError::CorruptImage(_)),
  )
  mut_patch_i64_le(zero_items, 8, 0L)
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(zero_items))
    })
    is Some(KllError::CorruptImage(_)),
  )
}

///|
test "weights_match_n does not wrap in 64 bits" {
  fn levels_with_top(top : Int32) -> Array[Int32] {
    let arr = Array::make(62, 0)
    for i = 1; i <= 60; i = i + 1 {
      arr[i] = i
    }
    arr[61] = 60 + top
    arr
  }

  let max_n = @int64.MAX_VALUE
  assert_eq(weights_match_n(levels_with_top(7), 61, max_n), true)
  assert_eq(weights_match_n(levels_with_top(7), 61, max_n - 1L), false)
  assert_eq(weights_match_n(levels_with_top(8), 61, max_n), false)
  assert_eq(weights_match_n(levels_with_top(23), 61, max_n), false)
  assert_eq(weights_match_n([5, 5], 1, 0L), true)
  assert_eq(weights_match_n([0, 3, 3, 4], 3, 7L), true)
}

///|
test "rejects invalid query arguments: out-of-range rank, NaN, and unsorted split points" {
  let dsk = KllDoublesSketch::new()
  let fsk = KllFloatsSketch::new()
  let lsk = KllLongsSketch::new()
  for i = 1; i <= 10; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }

  let bad_ranks = [-0.001, -1.0, 1.001, 2.0, @double.not_a_number]
  for r in bad_ranks {
    assert_true(
      wb_capture_err(() => dsk.get_quantile(r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => dsk.get_quantiles([0.5, r]))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => fsk.get_quantile(r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => lsk.get_quantile(r))
      is Some(KllError::InvalidRank(_)),
    )
  }

  assert_true(
    wb_capture_err(() => dsk.get_rank(@double.not_a_number))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => dsk.get_ranks([1.0, @double.not_a_number]))
    is Some(KllError::InvalidArgument(_)),
  )
  let fnan = Float::from_double(@double.not_a_number)
  assert_true(
    wb_capture_err(() => fsk.get_rank(fnan))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => fsk.get_ranks([(1.0 : Float), fnan]))
    is Some(KllError::InvalidArgument(_)),
  )

  assert_true(
    wb_capture_err(() => dsk.get_cdf([2.0, 2.0]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => dsk.get_pmf([3.0, 1.0]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => dsk.get_cdf([@double.not_a_number]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => dsk.get_pmf([1.0, @double.not_a_number]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => fsk.get_cdf([(2.0 : Float), (2.0 : Float)]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => fsk.get_pmf([fnan]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => lsk.get_cdf([5L, 5L]))
    is Some(KllError::InvalidSplitPoints(_)),
  )
  assert_true(
    wb_capture_err(() => lsk.get_pmf([5L, 3L]))
    is Some(KllError::InvalidSplitPoints(_)),
  )

  assert_true(
    wb_capture_err(() => dsk.update_weighted(1.0, 0L))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => fsk.update_weighted((1.0 : Float), -1L))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => lsk.update_weighted(1L, 0L))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => lsk.update_weighted(1L, @int64.MAX_VALUE))
    is Some(KllError::CountOverflow(_)),
  )
}

///|
test "rejects corrupt minK, NaN payloads, inverted min/max, and merge overflow" {
  // 1. Corrupt minK (< 8 or > k)
  let dsk = KllDoublesSketch::new(k=100)
  for i = 1; i <= 50; i = i + 1 {
    dsk.update(i.to_double())
  }
  let db = dsk.to_bytes()
  for bad_min_k in [0, 7, 101, 200] {
    let buf = bytes_to_mut_array(db)
    mut_patch_u16_le(buf, 16, bad_min_k)
    assert_true(
      wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(buf)))
      is Some(KllError::CorruptImage(_)),
    )
  }

  // 2. NaN in single-item double & float images
  let single_d = KllDoublesSketch::new()
  single_d.update(1.0)
  let sd_nan = bytes_to_mut_array(single_d.to_bytes())
  mut_patch_i64_le(sd_nan, 8, 0x7FF8000000000000L)
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(sd_nan)))
    is Some(KllError::CorruptImage(_)),
  )

  let single_f = KllFloatsSketch::new()
  single_f.update((1.0 : Float))
  let sf_nan = bytes_to_mut_array(single_f.to_bytes())
  mut_patch_i32_le(sf_nan, 8, 0x7FC00000)
  assert_true(
    wb_capture_err(() => KllFloatsSketch::from_bytes(Bytes::from_array(sf_nan)))
    is Some(KllError::CorruptImage(_)),
  )

  // 3. NaN in compact full minItem, maxItem, and retained item (doubles)
  for nan_offset in [24, 32, 40] {
    let buf = bytes_to_mut_array(db)
    mut_patch_i64_le(buf, nan_offset, 0x7FF8000000000000L)
    assert_true(
      wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(buf)))
      is Some(KllError::CorruptImage(_)),
    )
  }

  // 4. Inverted minItem > maxItem for doubles and longs
  let d_inv = bytes_to_mut_array(db)
  for i = 0; i < 8; i = i + 1 {
    let tmp = d_inv[24 + i]
    d_inv[24 + i] = d_inv[32 + i]
    d_inv[32 + i] = tmp
  }
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_inv)))
    is Some(KllError::CorruptImage(_)),
  )

  let lsk = KllLongsSketch::new(k=100)
  for i = 1; i <= 50; i = i + 1 {
    lsk.update(i.to_int64())
  }
  let l_inv = bytes_to_mut_array(lsk.to_bytes())
  for i = 0; i < 8; i = i + 1 {
    let tmp = l_inv[24 + i]
    l_inv[24 + i] = l_inv[32 + i]
    l_inv[32 + i] = tmp
  }
  assert_true(
    wb_capture_err(() => KllLongsSketch::from_bytes(Bytes::from_array(l_inv)))
    is Some(KllError::CorruptImage(_)),
  )

  // 5. Merge count overflow detection
  let big1 = KllLongsSketch::new(k=20)
  let big2 = KllLongsSketch::new(k=20)
  let half_plus = (1L << 60) + 1L
  big1.update_weighted(1L, half_plus)
  big1.update_weighted(2L, 1L << 60)
  big1.update_weighted(3L, 1L << 60)
  big1.update_weighted(4L, 1L << 60)
  big2.update_weighted(5L, 1L << 60)
  big2.update_weighted(6L, 1L << 60)
  big2.update_weighted(7L, 1L << 60)
  big2.update_weighted(8L, 1L << 60)
  assert_true(
    wb_capture_err(() => big1.merge(big2)) is Some(KllError::CountOverflow(_)),
  )
}

///|
test "regression: update_slice Int32 overflow, CompactFull item bounds, and max_serialized_size_bytes overflow" {
  // 1. update_slice Int32 overflow (offset = INT32_MAX, length = 1 and vice versa)
  let dsk = KllDoublesSketch::new()
  let fsk = KllFloatsSketch::new()
  let lsk = KllLongsSketch::new()
  assert_true(
    wb_capture_err(() => dsk.update_slice([1.0, 2.0], 2147483647, 1))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => dsk.update_slice([1.0, 2.0], 1, 2147483647))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => fsk.update_slice([(1.0 : Float)], 2147483647, 1))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => lsk.update_slice([1L], 2147483647, 1))
    is Some(KllError::InvalidArgument(_)),
  )

  // 2. CompactFull retained item outside [min_item, max_item]
  let d2 = KllDoublesSketch::new(k=100)
  let f2 = KllFloatsSketch::new(k=100)
  let l2 = KllLongsSketch::new(k=100)
  for i = 10; i <= 20; i = i + 1 {
    d2.update(i.to_double())
    f2.update(Float::from_int(i))
    l2.update(i.to_int64())
  }
  // Doubles: header(20) + levels(4) + min(8) + max(8) = 40 -> first retained item at 40
  let d_low = bytes_to_mut_array(d2.to_bytes())
  mut_patch_i64_le(d_low, 40, 5.0.reinterpret_as_int64())
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_low)))
    is Some(KllError::CorruptImage(_)),
  )
  let d_high = bytes_to_mut_array(d2.to_bytes())
  mut_patch_i64_le(d_high, 40, 25.0.reinterpret_as_int64())
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_high)))
    is Some(KllError::CorruptImage(_)),
  )

  // Floats: header(20) + levels(4) + min(4) + max(4) = 32 -> first retained item at 32
  let f_low = bytes_to_mut_array(f2.to_bytes())
  mut_patch_i32_le(f_low, 32, (5.0 : Float).reinterpret_as_int())
  assert_true(
    wb_capture_err(() => KllFloatsSketch::from_bytes(Bytes::from_array(f_low)))
    is Some(KllError::CorruptImage(_)),
  )

  // Longs: first retained item at 40
  let l_high = bytes_to_mut_array(l2.to_bytes())
  mut_patch_i64_le(l_high, 40, 999L)
  assert_true(
    wb_capture_err(() => KllLongsSketch::from_bytes(Bytes::from_array(l_high)))
    is Some(KllError::CorruptImage(_)),
  )

  // CompactFull with n == 1 but min_item != max_item
  let hist_d = Bytes::from_array([
    b'\x05', b'\x01', b'\x0F', b'\x00', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x01',
    b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x00',
    b'\x01', b'\x00', b'\xC7', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\x00', b'\x00', b'\xF0', b'\x3F', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\x00', b'\x00', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\xF0', b'\x3F',
  ])
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(hist_d))
    is Some(KllError::CorruptImage(_)),
  )

  // 3. max_serialized_size_bytes does not overflow Int64 shift at extreme k and n
  let max_65535 = KllDoublesSketch::max_serialized_size_bytes(
    65535,
    @int64.MAX_VALUE,
  )
  let max_200 = KllDoublesSketch::max_serialized_size_bytes(
    200,
    @int64.MAX_VALUE,
  )
  assert_true(max_200 > 0 && max_200 < 20000)
  assert_true(max_65535 > max_200 && max_65535 < 2000000)
}

///|
test "strict validation for get_k_from_epsilon, evenly_spaced_*, and preamble flags" {
  // get_k_from_epsilon rejects NaN, <= 0, >= 1
  for bad_eps in [@double.not_a_number, -0.1, 0.0, 1.0, 2.0] {
    assert_true(
      wb_capture_err(() => get_k_from_epsilon(bad_eps, false))
      is Some(KllError::InvalidArgument(_)),
    )
  }

  // evenly_spaced_* rejects +/-Infinity, equal endpoints, and reverse ranges
  let pos_inf = 1.0 / 0.0
  let neg_inf = -1.0 / 0.0
  assert_true(
    wb_capture_err(() => evenly_spaced_doubles(0.0, pos_inf, 3))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => evenly_spaced_doubles(neg_inf, 1.0, 3))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => evenly_spaced_doubles(5.0, 5.0, 3))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => evenly_spaced_doubles(10.0, 1.0, 3))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => evenly_spaced_floats((10.0 : Float), (1.0 : Float), 3))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => {
      evenly_spaced_floats((0.0 : Float), Float::from_double(pos_inf), 3)
    })
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => evenly_log_spaced(10.0, 1.0, 3))
    is Some(KllError::InvalidArgument(_)),
  )
  assert_true(
    wb_capture_err(() => evenly_log_spaced(1.0, pos_inf, 3))
    is Some(KllError::InvalidArgument(_)),
  )

  // Unknown reserved high flag bits rejected
  let empty = KllDoublesSketch::new().to_bytes()
  for bad_bit in [0x08, 0x10, 0x80] {
    let buf = bytes_to_mut_array(empty)
    buf[3] = (buf[3].to_int() | bad_bit).to_byte()
    assert_all_types_reject_corrupt(Bytes::from_array(buf))
  }

  // CompactSingle without SINGLE_ITEM flag rejected
  let single = KllDoublesSketch::new()
  single.update(1.0)
  let s_no_flag = bytes_to_mut_array(single.to_bytes())
  s_no_flag[3] = b'\x00'
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(s_no_flag))
    })
    is Some(KllError::CorruptImage(_)),
  )
}

///|
test "regression: quantile bound rank validation and unsorted CompactFull level rejection" {
  let dsk = KllDoublesSketch::new(k=200)
  let fsk = KllFloatsSketch::new(k=200)
  let lsk = KllLongsSketch::new(k=200)
  for i = 1; i <= 500; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }

  // Out-of-range rank must be rejected by get_quantile_lower_bound / get_quantile_upper_bound
  for bad_r in [-0.005, 1.005, @double.not_a_number] {
    assert_true(
      wb_capture_err(() => dsk.get_quantile_lower_bound(bad_r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => dsk.get_quantile_upper_bound(bad_r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => fsk.get_quantile_lower_bound(bad_r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => fsk.get_quantile_upper_bound(bad_r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => lsk.get_quantile_lower_bound(bad_r))
      is Some(KllError::InvalidRank(_)),
    )
    assert_true(
      wb_capture_err(() => lsk.get_quantile_upper_bound(bad_r))
      is Some(KllError::InvalidRank(_)),
    )
  }

  // get_rank_lower_bound / get_rank_upper_bound stay clamped within [0.0, 1.0]
  assert_eq(dsk.get_rank_lower_bound(1.5), 1.0)
  assert_eq(dsk.get_rank_upper_bound(-0.5), 0.0)
  assert_eq(fsk.get_rank_lower_bound(1.5), 1.0)
  assert_eq(lsk.get_rank_upper_bound(-0.5), 0.0)

  // Unsorted level 0 marked LEVEL_ZERO_SORTED=true must be rejected
  let small_d = KllDoublesSketch::new(k=20)
  small_d.update(10.0)
  small_d.update(1.0)
  // Force sorted flag on unsorted level-0 bytes (items stored in reverse push order: [1.0, 10.0] or swap)
  let b_unsorted = bytes_to_mut_array(small_d.to_bytes())
  // Ensure first item > second item at offsets 40 and 48, and set LEVEL_ZERO_SORTED bit (2)
  mut_patch_i64_le(b_unsorted, 40, 10.0.reinterpret_as_int64())
  mut_patch_i64_le(b_unsorted, 48, 1.0.reinterpret_as_int64())
  b_unsorted[3] = (b_unsorted[3].to_int() | 2).to_byte()
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(b_unsorted))
    })
    is Some(KllError::CorruptImage(_)),
  )

  // Unsorted level >= 1 must be rejected
  let db = bytes_to_mut_array(dsk.to_bytes())
  // dsk has n=500, k=200 -> 2 levels (level 0 and level 1).
  // levels array at offset 20..27 (8 bytes), min/max at 28..43 (16 bytes), items start at 44.
  let lvl0 = db[20].to_int() |
    (db[21].to_int() << 8) |
    (db[22].to_int() << 16) |
    (db[23].to_int() << 24)
  let lvl1 = db[24].to_int() |
    (db[25].to_int() << 8) |
    (db[26].to_int() << 16) |
    (db[27].to_int() << 24)
  let lvl1_offset = 44 + (lvl1 - lvl0) * 8
  // Swap first two elements of level 1 (which are strictly increasing)
  for i = 0; i < 8; i = i + 1 {
    let tmp = db[lvl1_offset + i]
    db[lvl1_offset + i] = db[lvl1_offset + 8 + i]
    db[lvl1_offset + 8 + i] = tmp
  }
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(db)))
    is Some(KllError::CorruptImage(_)),
  )
}

///|
test "serVer=3 updatable format round-trip and adversarial corruption checks" {
  // 1. Empty updatable sketch is valid (mirrors KllCorruptNTest.acceptsEmptyUpdatable)
  let empty_d = KllDoublesSketch::new(k=20)
  let empty_f = KllFloatsSketch::new(k=20)
  let empty_l = KllLongsSketch::new(k=20)
  assert_eq(
    KllDoublesSketch::from_bytes(empty_d.to_updatable_bytes()).is_empty(),
    true,
  )
  assert_eq(
    KllFloatsSketch::from_bytes(empty_f.to_updatable_bytes()).is_empty(),
    true,
  )
  assert_eq(
    KllLongsSketch::from_bytes(empty_l.to_updatable_bytes()).is_empty(),
    true,
  )

  // 2. Non-empty multi-level updatable round-trip for doubles, floats, and longs
  let dsk = KllDoublesSketch::new(k=200)
  let fsk = KllFloatsSketch::new(k=200)
  let lsk = KllLongsSketch::new(k=200)
  for i = 1; i <= 1000; i = i + 1 {
    dsk.update(i.to_double())
    fsk.update(Float::from_int(i))
    lsk.update(i.to_int64())
  }
  let du = dsk.to_updatable_bytes()
  let fu = fsk.to_updatable_bytes()
  let lu = lsk.to_updatable_bytes()

  let d_rt = KllDoublesSketch::from_bytes(du)
  assert_eq(d_rt.get_n(), 1000L)
  assert_eq(d_rt.get_num_retained(), dsk.get_num_retained())
  assert_eq(d_rt.get_min_item(), 1.0)
  assert_eq(d_rt.get_max_item(), 1000.0)
  assert_eq(d_rt.get_quantile(0.5), dsk.get_quantile(0.5))

  let f_rt = KllFloatsSketch::from_bytes(fu)
  assert_eq(f_rt.get_n(), 1000L)
  assert_eq(f_rt.get_quantile(0.5), fsk.get_quantile(0.5))

  let l_rt = KllLongsSketch::from_bytes(lu)
  assert_eq(l_rt.get_n(), 1000L)
  assert_eq(l_rt.get_quantile(0.5), lsk.get_quantile(0.5))

  // 3. Updatable tampered capacity (mirrors KllCorruptLevelsTest.checkUpdatableCapacity)
  let d_cap = bytes_to_mut_array(du)
  let num_levels = du[18].to_int()
  let top_lvl_adr = 20 + num_levels * 4
  let orig_lvl0 = du[20].to_int() |
    (du[21].to_int() << 8) |
    (du[22].to_int() << 16) |
    (du[23].to_int() << 24)
  let orig_top = du[top_lvl_adr].to_int() |
    (du[top_lvl_adr + 1].to_int() << 8) |
    (du[top_lvl_adr + 2].to_int() << 16) |
    (du[top_lvl_adr + 3].to_int() << 24)
  mut_patch_i32_le(d_cap, 20, orig_lvl0 + (1 << 20))
  mut_patch_i32_le(d_cap, top_lvl_adr, orig_top + (1 << 20))
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_cap)))
    is Some(KllError::CorruptImage(_)),
  )

  // 4. Updatable large k=65535 and numLevels=61 (mirrors KllCorruptLevelsTest.checkUpdatableLargeKAndNumLevels)
  let d_big = bytes_to_mut_array(du)
  mut_patch_u16_le(d_big, 4, 65535)
  d_big[18] = b'\x3D'
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(Bytes::from_array(d_big)))
    is Some(KllError::CorruptImage(_)),
  )

  // 5. Updatable levels array truncated past end (mirrors checkLevelsArrayPastEnd)
  let d_trunc_lvls = Bytes::from_array(FixedArray::makei(32, fn(i) { du[i] }))
  assert_true(
    wb_capture_err(() => KllDoublesSketch::from_bytes(d_trunc_lvls))
    is Some(KllError::CorruptImage(_)),
  )

  // 6. Non-empty updatable image retaining 0 items rejected
  let d_no_items = bytes_to_mut_array(empty_d.to_updatable_bytes())
  mut_patch_i64_le(d_no_items, 8, 5L)
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(d_no_items))
    })
    is Some(KllError::CorruptImage(_)),
  )

  // 7. Contradictory flags on Updatable (EMPTY with n > 0, SINGLE_ITEM with n > 1)
  let d_empty_flag = bytes_to_mut_array(du)
  d_empty_flag[3] = (d_empty_flag[3].to_int() | EMPTY_BIT_MASK).to_byte()
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(d_empty_flag))
    })
    is Some(KllError::CorruptImage(_)),
  )
  let d_single_flag = bytes_to_mut_array(du)
  d_single_flag[3] = (d_single_flag[3].to_int() | SINGLE_ITEM_BIT_MASK).to_byte()
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(d_single_flag))
    })
    is Some(KllError::CorruptImage(_)),
  )

  // 8. Contradictory SINGLE_ITEM flag on CompactFull with n > 1
  let d_cf_single = bytes_to_mut_array(dsk.to_bytes())
  d_cf_single[3] = (d_cf_single[3].to_int() | SINGLE_ITEM_BIT_MASK).to_byte()
  assert_true(
    wb_capture_err(() => {
      KllDoublesSketch::from_bytes(Bytes::from_array(d_cf_single))
    })
    is Some(KllError::CorruptImage(_)),
  )
}
