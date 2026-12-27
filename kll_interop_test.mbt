// Cross-language binary compatibility test vectors derived from:
// Apache DataSketches Java (https://github.com/apache/datasketches-java)
// Copyright 2019-2026 The Apache Software Foundation
// Copyright 2015-2018 Yahoo Inc. / 2019-2020 Verizon Media / 2021-2025 Yahoo Inc.
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// Generated using org.apache.datasketches:datasketches-java:9.1.0 and historical
// C++ v1 fixtures (`kll_sketch_double_one_item_v1.sk`, `kll_sketch_float_one_item_v1.sk`).

///|
test "interop: historical C++ v1 single-item fixtures" {
  let hist_d_bytes = Bytes::from_array([
    b'\x05', b'\x01', b'\x0F', b'\x00', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x01',
    b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x00',
    b'\x01', b'\x00', b'\xC7', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\x00', b'\x00', b'\xF0', b'\x3F', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\x00', b'\xF0', b'\x3F', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\xF0', b'\x3F',
  ])
  let dsk = @kll_sketch.KllDoublesSketch::from_bytes(hist_d_bytes)
  assert_eq(dsk.is_empty(), false)
  assert_eq(dsk.is_estimation_mode(), false)
  assert_eq(dsk.get_k(), 200)
  assert_eq(dsk.get_n(), 1L)
  assert_eq(dsk.get_num_retained(), 1)
  assert_eq(dsk.get_min_item(), 1.0)
  assert_eq(dsk.get_max_item(), 1.0)
  assert_eq(dsk.get_quantile(0.5), 1.0)
  assert_eq(dsk.get_rank(1.0, criteria=Inclusive), 1.0)
  assert_eq(dsk.get_rank(1.0, criteria=Exclusive), 0.0)

  let hist_f_bytes = Bytes::from_array([
    b'\x05', b'\x01', b'\x0F', b'\x00', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x01',
    b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x00',
    b'\x01', b'\x00', b'\xC7', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
    b'\x3F', b'\x00', b'\x00', b'\x80', b'\x3F', b'\x00', b'\x00', b'\x80', b'\x3F',
  ])
  let fsk = @kll_sketch.KllFloatsSketch::from_bytes(hist_f_bytes)
  assert_eq(fsk.is_empty(), false)
  assert_eq(fsk.is_estimation_mode(), false)
  assert_eq(fsk.get_k(), 200)
  assert_eq(fsk.get_n(), 1L)
  assert_eq(fsk.get_num_retained(), 1)
  assert_eq(fsk.get_min_item(), (1.0 : Float))
  assert_eq(fsk.get_max_item(), (1.0 : Float))
  assert_eq(fsk.get_quantile(0.5), (1.0 : Float))
}

///|
test "interop: Java -> MoonBit KllDoublesSketch vectors" {
  {
    let sk = @kll_sketch.KllDoublesSketch::from_bytes(
      Bytes::from_array([
        b'\x02', b'\x01', b'\x0F', b'\x01', b'\xC8', b'\x00', b'\x08', b'\x00',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 0L)
    assert_eq(sk.get_num_retained(), 0)
    assert_eq(sk.is_empty(), true)
    assert_eq(sk.is_estimation_mode(), false)
  }
  {
    let sk = @kll_sketch.KllDoublesSketch::from_bytes(
      Bytes::from_array([
        b'\x02', b'\x02', b'\x0F', b'\x04', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x3F',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 1L)
    assert_eq(sk.get_num_retained(), 1)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.is_estimation_mode(), false)
    assert_eq(sk.get_min_item(), 1.0)
    assert_eq(sk.get_max_item(), 1.0)
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), 1.0)
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), 1.0)
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), 1.0)
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), 1.0)
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), 1.0)
    assert_eq(sk.get_rank(1.0, criteria=Inclusive), 1.0)
    assert_eq(sk.get_rank(1.0, criteria=Exclusive), 0.0)
  }
  {
    let sk = @kll_sketch.KllDoublesSketch::from_bytes(
      Bytes::from_array([
        b'\x05', b'\x01', b'\x0F', b'\x00', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x0A',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x00',
        b'\x01', b'\x00', b'\xBE', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xF0', b'\x3F', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x24', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x24', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x22', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x1C', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x18', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x14', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x10', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x08', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\xF0', b'\x3F',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 10L)
    assert_eq(sk.get_num_retained(), 10)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.is_estimation_mode(), false)
    assert_eq(sk.get_min_item(), 1.0)
    assert_eq(sk.get_max_item(), 10.0)
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), 1.0)
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), 3.0)
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), 3.0)
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 5.0)
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), 6.0)
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), 8.0)
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), 8.0)
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), 10.0)
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), 10.0)
    assert_eq(sk.get_rank(5.5, criteria=Inclusive), 0.5)
    assert_eq(sk.get_rank(5.5, criteria=Exclusive), 0.5)
    let cdf = sk.get_cdf([2.5, 5.0, 7.5], criteria=Inclusive)
    let pmf = sk.get_pmf([2.5, 5.0, 7.5], criteria=Exclusive)
    assert_true((cdf[0] - 0.2).abs() < 1.0e-12)
    assert_true((pmf[0] - 0.2).abs() < 1.0e-12)
    assert_true((cdf[1] - 0.5).abs() < 1.0e-12)
    assert_true((pmf[1] - 0.2).abs() < 1.0e-12)
    assert_true((cdf[2] - 0.7).abs() < 1.0e-12)
    assert_true((pmf[2] - 0.29999999999999993).abs() < 1.0e-12)
    assert_true((cdf[3] - 1.0).abs() < 1.0e-12)
    assert_true((pmf[3] - 0.30000000000000004).abs() < 1.0e-12)
  }
  {
    let sk = @kll_sketch.KllDoublesSketch::from_bytes(
      Bytes::from_array([
        b'\x05', b'\x01', b'\x0F', b'\x00', b'\x32', b'\x00', b'\x08', b'\x00', b'\xE8',
        b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x32', b'\x00',
        b'\x05', b'\x00', b'\x03', b'\x00', b'\x00', b'\x00', b'\x2D', b'\x00', b'\x00',
        b'\x00', b'\x34', b'\x00', b'\x00', b'\x00', b'\x34', b'\x00', b'\x00', b'\x00',
        b'\x5A', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\xF0', b'\x3F', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40',
        b'\x8F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x8F',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x38', b'\x8F', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x8F', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x8F', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x20', b'\x8F', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x18', b'\x8F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x10', b'\x8F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x08', b'\x8F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x8F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF8', b'\x8E',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x8E', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE8', b'\x8E', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\xE0', b'\x8E', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xD8', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\xD0', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\xC8', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\xC0', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8',
        b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x8E',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA8', b'\x8E', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x8E', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x98', b'\x8E', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x90', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x88', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x80', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x78', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x70',
        b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x68', b'\x8E',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x8E', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x58', b'\x8E', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x50', b'\x8E', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x48', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x40', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x38', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x30', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x28',
        b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x8E',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x18', b'\x8E', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x10', b'\x8E', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x08', b'\x8E', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x8E', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\xF8', b'\x8D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x88', b'\x8D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x98', b'\x8D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA8',
        b'\x8D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8', b'\x8D',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x8D', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD8', b'\x8D', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\xE8', b'\x8D', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x1C', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x18', b'\x80', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\xA8', b'\x84', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\xE8', b'\x84', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30',
        b'\x85', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x70', b'\x85',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x85', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF8', b'\x85', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x38', b'\x86', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x78', b'\x86', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\xC0', b'\x86', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x40', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
        b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x87',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x88', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x88', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x88', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xB8', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\xF8', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x38', b'\x89', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x78', b'\x89', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0',
        b'\x89', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x8A',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x8A', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x68', b'\x8A', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\xA8', b'\x8A', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xE8', b'\x8A', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x28', b'\x8B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x68', b'\x8B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\xA8', b'\x8B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE8',
        b'\x8B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x8C',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x68', b'\x8C', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA8', b'\x8C', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\xE8', b'\x8C', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x28', b'\x8D', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x68', b'\x8D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x2E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x3F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
        b'\x47', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x4F',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x53', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x57', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x5C', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x62', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x64', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x66', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE0',
        b'\x67', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE0', b'\x69',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE0', b'\x6B', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x6D', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x6F', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xE0', b'\x70', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\xE0', b'\x71', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\xF0', b'\x72', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\xF0', b'\x73', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x75', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x76',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x77', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x78', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x78', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xF0', b'\x79', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\xF0', b'\x7A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x7C', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x7D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x7E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x7E',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x7F', b'\x40',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x98', b'\x80', b'\x40', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x81', b'\x40', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\xA0', b'\x81', b'\x40', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x20', b'\x82', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\xA0', b'\x82', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x20', b'\x83', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0',
        b'\x83', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x18', b'\x84',
        b'\x40',
      ]),
    )
    assert_eq(sk.get_k(), 50)
    assert_eq(sk.get_n(), 1000L)
    assert_eq(sk.get_num_retained(), 127)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.is_estimation_mode(), true)
    assert_eq(sk.get_min_item(), 1.0)
    assert_eq(sk.get_max_item(), 1000.0)
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), 1.0)
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), 1.0)
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), 254.0)
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), 254.0)
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 495.0)
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), 495.0)
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), 752.0)
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), 752.0)
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), 1000.0)
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), 1000.0)
    assert_eq(sk.get_rank(500.5, criteria=Inclusive), 0.504)
    assert_eq(sk.get_rank(500.5, criteria=Exclusive), 0.504)
    let cdf = sk.get_cdf([250.0, 500.0, 750.0], criteria=Inclusive)
    let pmf = sk.get_pmf([250.0, 500.0, 750.0], criteria=Exclusive)
    assert_true((cdf[0] - 0.248).abs() < 1.0e-12)
    assert_true((pmf[0] - 0.248).abs() < 1.0e-12)
    assert_true((cdf[1] - 0.504).abs() < 1.0e-12)
    assert_true((pmf[1] - 0.256).abs() < 1.0e-12)
    assert_true((cdf[2] - 0.744).abs() < 1.0e-12)
    assert_true((pmf[2] - 0.24).abs() < 1.0e-12)
    assert_true((cdf[3] - 1.0).abs() < 1.0e-12)
    assert_true((pmf[3] - 0.256).abs() < 1.0e-12)
  }
  let sk = @kll_sketch.KllDoublesSketch::from_bytes(
    Bytes::from_array([
      b'\x05', b'\x01', b'\x0F', b'\x00', b'\x64', b'\x00', b'\x08', b'\x00', b'\x20',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x00',
      b'\x04', b'\x00', b'\x0F', b'\x00', b'\x00', b'\x00', b'\x0F', b'\x00', b'\x00',
      b'\x00', b'\x7F', b'\x00', b'\x00', b'\x00', b'\xD3', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x3F', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x89', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x20', b'\x6B', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x60', b'\x6B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xA0', b'\x6B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xE0', b'\x6B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20',
      b'\x6C', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x6C',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x6C', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE0', b'\x6C', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x6D', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x60', b'\x6D', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xA0', b'\x6D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xE0', b'\x6D', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x20', b'\x6E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60',
      b'\x6E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x6E',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE0', b'\x6E', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x6F', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x6F', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xA0', b'\x6F', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xE0', b'\x6F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x10', b'\x70', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x30', b'\x70', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x50',
      b'\x70', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x70', b'\x70',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x90', b'\x70', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x70', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xD0', b'\x70', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xF0', b'\x70', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x10', b'\x71', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x30', b'\x71', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x50', b'\x71', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x70',
      b'\x71', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x90', b'\x71',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x71', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD0', b'\x71', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x71', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x10', b'\x72', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x30', b'\x72', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x50', b'\x72', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x70', b'\x72', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x90',
      b'\x72', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x72',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD0', b'\x72', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x72', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x10', b'\x73', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x30', b'\x73', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x50', b'\x73', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x70', b'\x73', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x90', b'\x73', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0',
      b'\x73', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD0', b'\x73',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x73', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x10', b'\x74', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x74', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x50', b'\x74', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x70', b'\x74', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x90', b'\x74', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xB0', b'\x74', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD0',
      b'\x74', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x74',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x10', b'\x75', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x75', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x50', b'\x75', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x70', b'\x75', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x90', b'\x75', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xB0', b'\x75', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xD0', b'\x75', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0',
      b'\x75', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x10', b'\x76',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x76', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x50', b'\x76', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x70', b'\x76', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x90', b'\x76', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xB0', b'\x76', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xD0', b'\x76', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xF0', b'\x76', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x10',
      b'\x77', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x77',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x77', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x77', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x77', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xC0', b'\x77', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xE0', b'\x77', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x78', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x20', b'\x78', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40',
      b'\x78', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x78',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x78', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x78', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x78', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xE0', b'\x78', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x79', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xC8', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xD8', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE8',
      b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF8', b'\x87',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x08', b'\x88', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x18', b'\x88', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x88', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x38', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x48', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x58', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x68', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x78',
      b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x88', b'\x88',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x98', b'\x88', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA8', b'\x88', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8', b'\x88', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xC8', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xD8', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xF0', b'\x88', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x89', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x18',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x24', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x2C', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x32', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x36', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x3A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x3E', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x41', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x43', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x45',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x47', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x49', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x4B', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x4D', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x4F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x80', b'\x50', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x80', b'\x51', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
      b'\x52', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x53',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x54', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x55', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x56', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x80', b'\x57', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x80', b'\x58', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x40', b'\x59', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x40', b'\x5A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40',
      b'\x5B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x5C',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x5D', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x5E', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x5F', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x20', b'\x60', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xA0', b'\x60', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x20', b'\x61', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xA0', b'\x61', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20',
      b'\x62', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x62',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x63', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x63', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x64', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xA0', b'\x64', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x20', b'\x65', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xA0', b'\x65', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x20', b'\x66', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0',
      b'\x66', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x67',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x67', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x68', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x68', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x20', b'\x69', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xA0', b'\x69', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x20', b'\x6A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xA0', b'\x6A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x18',
      b'\x84', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x38', b'\x84',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x58', b'\x84', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x78', b'\x84', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x98', b'\x84', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xB8', b'\x84', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xD8', b'\x84', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xF8', b'\x84', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x18', b'\x85', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x38',
      b'\x85', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x58', b'\x85',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x78', b'\x85', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x98', b'\x85', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8', b'\x85', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xD8', b'\x85', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xF8', b'\x85', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x18', b'\x86', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x38', b'\x86', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x58',
      b'\x86', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x78', b'\x86',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x98', b'\x86', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8', b'\x86', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xD8', b'\x86', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xF8', b'\x86', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x18', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x38', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x60', b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
      b'\x87', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA0', b'\x87',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x87', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x79', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x79', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x30', b'\x7A', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xB0', b'\x7A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x30', b'\x7B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xB0', b'\x7B', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30',
      b'\x7C', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x7C',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x7D', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB0', b'\x7D', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x30', b'\x7E', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xD0', b'\x7E', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x50', b'\x7F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xD0', b'\x7F', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x28', b'\x80', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x68',
      b'\x80', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA8', b'\x80',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE8', b'\x80', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x81', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x68', b'\x81', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xA8', b'\x81', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xE8', b'\x81', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x38', b'\x82', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x78', b'\x82', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8',
      b'\x82', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF8', b'\x82',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x38', b'\x83', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x78', b'\x83', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xB8', b'\x83', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xF8', b'\x83', b'\x40',
    ]),
  )
  assert_eq(sk.get_k(), 100)
  assert_eq(sk.get_min_k(), 40)
  assert_eq(sk.get_n(), 800L)
  assert_eq(sk.get_min_item(), 1.0)
  assert_eq(sk.get_max_item(), 800.0)
  assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 400.0)
  assert_eq(sk.get_rank(400.0, criteria=Inclusive), 0.5)
}

///|
test "interop: Java -> MoonBit KllFloatsSketch vectors" {
  {
    let sk = @kll_sketch.KllFloatsSketch::from_bytes(
      Bytes::from_array([
        b'\x02', b'\x01', b'\x0F', b'\x01', b'\xC8', b'\x00', b'\x08', b'\x00',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 0L)
    assert_eq(sk.get_num_retained(), 0)
    assert_eq(sk.is_empty(), true)
  }
  {
    let sk = @kll_sketch.KllFloatsSketch::from_bytes(
      Bytes::from_array([
        b'\x02', b'\x02', b'\x0F', b'\x04', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x00',
        b'\x00', b'\x80', b'\x3F',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 1L)
    assert_eq(sk.get_num_retained(), 1)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.get_min_item(), (1.0 : Float))
    assert_eq(sk.get_max_item(), (1.0 : Float))
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), (1.0 : Float))
    assert_eq(sk.get_rank((1.0 : Float), criteria=Inclusive), 1.0)
    assert_eq(sk.get_rank((1.0 : Float), criteria=Exclusive), 0.0)
  }
  {
    let sk = @kll_sketch.KllFloatsSketch::from_bytes(
      Bytes::from_array([
        b'\x05', b'\x01', b'\x0F', b'\x00', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x0A',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x00',
        b'\x01', b'\x00', b'\xBE', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
        b'\x3F', b'\x00', b'\x00', b'\x20', b'\x41', b'\x00', b'\x00', b'\x20', b'\x41',
        b'\x00', b'\x00', b'\x10', b'\x41', b'\x00', b'\x00', b'\x00', b'\x41', b'\x00',
        b'\x00', b'\xE0', b'\x40', b'\x00', b'\x00', b'\xC0', b'\x40', b'\x00', b'\x00',
        b'\xA0', b'\x40', b'\x00', b'\x00', b'\x80', b'\x40', b'\x00', b'\x00', b'\x40',
        b'\x40', b'\x00', b'\x00', b'\x00', b'\x40', b'\x00', b'\x00', b'\x80', b'\x3F',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 10L)
    assert_eq(sk.get_num_retained(), 10)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.get_min_item(), (1.0 : Float))
    assert_eq(sk.get_max_item(), (10.0 : Float))
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), (1.0 : Float))
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), (3.0 : Float))
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), (3.0 : Float))
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), (5.0 : Float))
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), (6.0 : Float))
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), (8.0 : Float))
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), (8.0 : Float))
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), (10.0 : Float))
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), (10.0 : Float))
    assert_eq(sk.get_rank((5.5 : Float), criteria=Inclusive), 0.5)
    assert_eq(sk.get_rank((5.5 : Float), criteria=Exclusive), 0.5)
  }
  let sk = @kll_sketch.KllFloatsSketch::from_bytes(
    Bytes::from_array([
      b'\x05', b'\x01', b'\x0F', b'\x00', b'\x32', b'\x00', b'\x08', b'\x00', b'\xE8',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x32', b'\x00',
      b'\x05', b'\x00', b'\x03', b'\x00', b'\x00', b'\x00', b'\x2D', b'\x00', b'\x00',
      b'\x00', b'\x34', b'\x00', b'\x00', b'\x00', b'\x34', b'\x00', b'\x00', b'\x00',
      b'\x5A', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x3F', b'\x00',
      b'\x00', b'\x7A', b'\x44', b'\x00', b'\x00', b'\x7A', b'\x44', b'\x00', b'\xC0',
      b'\x79', b'\x44', b'\x00', b'\x80', b'\x79', b'\x44', b'\x00', b'\x40', b'\x79',
      b'\x44', b'\x00', b'\x00', b'\x79', b'\x44', b'\x00', b'\xC0', b'\x78', b'\x44',
      b'\x00', b'\x80', b'\x78', b'\x44', b'\x00', b'\x40', b'\x78', b'\x44', b'\x00',
      b'\x00', b'\x78', b'\x44', b'\x00', b'\xC0', b'\x77', b'\x44', b'\x00', b'\x80',
      b'\x77', b'\x44', b'\x00', b'\x40', b'\x77', b'\x44', b'\x00', b'\x00', b'\x77',
      b'\x44', b'\x00', b'\xC0', b'\x76', b'\x44', b'\x00', b'\x80', b'\x76', b'\x44',
      b'\x00', b'\x40', b'\x76', b'\x44', b'\x00', b'\x00', b'\x76', b'\x44', b'\x00',
      b'\xC0', b'\x75', b'\x44', b'\x00', b'\x80', b'\x75', b'\x44', b'\x00', b'\x40',
      b'\x75', b'\x44', b'\x00', b'\x00', b'\x75', b'\x44', b'\x00', b'\xC0', b'\x74',
      b'\x44', b'\x00', b'\x80', b'\x74', b'\x44', b'\x00', b'\x40', b'\x74', b'\x44',
      b'\x00', b'\x00', b'\x74', b'\x44', b'\x00', b'\xC0', b'\x73', b'\x44', b'\x00',
      b'\x80', b'\x73', b'\x44', b'\x00', b'\x40', b'\x73', b'\x44', b'\x00', b'\x00',
      b'\x73', b'\x44', b'\x00', b'\xC0', b'\x72', b'\x44', b'\x00', b'\x80', b'\x72',
      b'\x44', b'\x00', b'\x40', b'\x72', b'\x44', b'\x00', b'\x00', b'\x72', b'\x44',
      b'\x00', b'\xC0', b'\x71', b'\x44', b'\x00', b'\x80', b'\x71', b'\x44', b'\x00',
      b'\x40', b'\x71', b'\x44', b'\x00', b'\x00', b'\x71', b'\x44', b'\x00', b'\xC0',
      b'\x70', b'\x44', b'\x00', b'\x80', b'\x70', b'\x44', b'\x00', b'\x40', b'\x70',
      b'\x44', b'\x00', b'\x00', b'\x70', b'\x44', b'\x00', b'\xC0', b'\x6F', b'\x44',
      b'\x00', b'\x80', b'\x6C', b'\x44', b'\x00', b'\x00', b'\x6D', b'\x44', b'\x00',
      b'\x80', b'\x6D', b'\x44', b'\x00', b'\x00', b'\x6E', b'\x44', b'\x00', b'\x80',
      b'\x6E', b'\x44', b'\x00', b'\x00', b'\x6F', b'\x44', b'\x00', b'\x80', b'\x6F',
      b'\x44', b'\x00', b'\x00', b'\xE0', b'\x40', b'\x00', b'\x40', b'\x01', b'\x44',
      b'\x00', b'\x40', b'\x25', b'\x44', b'\x00', b'\x40', b'\x27', b'\x44', b'\x00',
      b'\x80', b'\x29', b'\x44', b'\x00', b'\x80', b'\x2B', b'\x44', b'\x00', b'\x80',
      b'\x2D', b'\x44', b'\x00', b'\x00', b'\x30', b'\x44', b'\x00', b'\x00', b'\x32',
      b'\x44', b'\x00', b'\x00', b'\x34', b'\x44', b'\x00', b'\x00', b'\x36', b'\x44',
      b'\x00', b'\x00', b'\x38', b'\x44', b'\x00', b'\x00', b'\x3A', b'\x44', b'\x00',
      b'\x00', b'\x3C', b'\x44', b'\x00', b'\x00', b'\x3E', b'\x44', b'\x00', b'\x00',
      b'\x40', b'\x44', b'\x00', b'\x00', b'\x42', b'\x44', b'\x00', b'\x00', b'\x44',
      b'\x44', b'\x00', b'\xC0', b'\x45', b'\x44', b'\x00', b'\xC0', b'\x47', b'\x44',
      b'\x00', b'\xC0', b'\x49', b'\x44', b'\x00', b'\xC0', b'\x4B', b'\x44', b'\x00',
      b'\x00', b'\x4E', b'\x44', b'\x00', b'\x00', b'\x50', b'\x44', b'\x00', b'\xC0',
      b'\x51', b'\x44', b'\x00', b'\xC0', b'\x53', b'\x44', b'\x00', b'\xC0', b'\x55',
      b'\x44', b'\x00', b'\xC0', b'\x57', b'\x44', b'\x00', b'\xC0', b'\x59', b'\x44',
      b'\x00', b'\xC0', b'\x5B', b'\x44', b'\x00', b'\xC0', b'\x5D', b'\x44', b'\x00',
      b'\xC0', b'\x5F', b'\x44', b'\x00', b'\x00', b'\x62', b'\x44', b'\x00', b'\xC0',
      b'\x63', b'\x44', b'\x00', b'\xC0', b'\x65', b'\x44', b'\x00', b'\xC0', b'\x67',
      b'\x44', b'\x00', b'\x00', b'\x6A', b'\x44', b'\x00', b'\x00', b'\x6C', b'\x44',
      b'\x00', b'\x00', b'\x70', b'\x41', b'\x00', b'\x00', b'\xF8', b'\x41', b'\x00',
      b'\x00', b'\x3C', b'\x42', b'\x00', b'\x00', b'\x80', b'\x42', b'\x00', b'\x00',
      b'\xA0', b'\x42', b'\x00', b'\x00', b'\xC0', b'\x42', b'\x00', b'\x00', b'\xDE',
      b'\x42', b'\x00', b'\x00', b'\xFE', b'\x42', b'\x00', b'\x00', b'\x0F', b'\x43',
      b'\x00', b'\x00', b'\x1F', b'\x43', b'\x00', b'\x00', b'\x2F', b'\x43', b'\x00',
      b'\x00', b'\x3F', b'\x43', b'\x00', b'\x00', b'\x4F', b'\x43', b'\x00', b'\x00',
      b'\x5F', b'\x43', b'\x00', b'\x00', b'\x6E', b'\x43', b'\x00', b'\x00', b'\x7E',
      b'\x43', b'\x00', b'\x00', b'\x87', b'\x43', b'\x00', b'\x80', b'\x8E', b'\x43',
      b'\x00', b'\x80', b'\x97', b'\x43', b'\x00', b'\x80', b'\x9F', b'\x43', b'\x00',
      b'\x00', b'\xA8', b'\x43', b'\x00', b'\x00', b'\xB0', b'\x43', b'\x00', b'\x00',
      b'\xB8', b'\x43', b'\x00', b'\x00', b'\xC0', b'\x43', b'\x00', b'\x80', b'\xC7',
      b'\x43', b'\x00', b'\x80', b'\xCF', b'\x43', b'\x00', b'\x80', b'\xD7', b'\x43',
      b'\x00', b'\x80', b'\xDF', b'\x43', b'\x00', b'\x80', b'\xE7', b'\x43', b'\x00',
      b'\x80', b'\xEF', b'\x43', b'\x00', b'\x00', b'\xF8', b'\x43', b'\x00', b'\x00',
      b'\x00', b'\x44', b'\x00', b'\x40', b'\x04', b'\x44', b'\x00', b'\x80', b'\x08',
      b'\x44', b'\x00', b'\x80', b'\x0C', b'\x44', b'\x00', b'\x80', b'\x10', b'\x44',
      b'\x00', b'\x40', b'\x14', b'\x44', b'\x00', b'\x40', b'\x18', b'\x44', b'\x00',
      b'\x40', b'\x1C', b'\x44', b'\x00', b'\x40', b'\x20', b'\x44',
    ]),
  )
  assert_eq(sk.get_k(), 50)
  assert_eq(sk.get_n(), 1000L)
  assert_eq(sk.get_num_retained(), 127)
  assert_eq(sk.is_empty(), false)
  assert_eq(sk.get_min_item(), (1.0 : Float))
  assert_eq(sk.get_max_item(), (1000.0 : Float))
  assert_eq(sk.get_quantile(0.0, criteria=Inclusive), (1.0 : Float))
  assert_eq(sk.get_quantile(0.0, criteria=Exclusive), (1.0 : Float))
  assert_eq(sk.get_quantile(0.25, criteria=Inclusive), (254.0 : Float))
  assert_eq(sk.get_quantile(0.25, criteria=Exclusive), (254.0 : Float))
  assert_eq(sk.get_quantile(0.5, criteria=Inclusive), (496.0 : Float))
  assert_eq(sk.get_quantile(0.5, criteria=Exclusive), (496.0 : Float))
  assert_eq(sk.get_quantile(0.75, criteria=Inclusive), (752.0 : Float))
  assert_eq(sk.get_quantile(0.75, criteria=Exclusive), (752.0 : Float))
  assert_eq(sk.get_quantile(1.0, criteria=Inclusive), (1000.0 : Float))
  assert_eq(sk.get_quantile(1.0, criteria=Exclusive), (1000.0 : Float))
  assert_eq(sk.get_rank((500.5 : Float), criteria=Inclusive), 0.504)
  assert_eq(sk.get_rank((500.5 : Float), criteria=Exclusive), 0.504)
}

///|
test "interop: Java -> MoonBit KllLongsSketch vectors" {
  {
    let sk = @kll_sketch.KllLongsSketch::from_bytes(
      Bytes::from_array([
        b'\x02', b'\x01', b'\x0F', b'\x01', b'\xC8', b'\x00', b'\x08', b'\x00',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 0L)
    assert_eq(sk.get_num_retained(), 0)
    assert_eq(sk.is_empty(), true)
  }
  {
    let sk = @kll_sketch.KllLongsSketch::from_bytes(
      Bytes::from_array([
        b'\x02', b'\x02', b'\x0F', b'\x04', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x01',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 1L)
    assert_eq(sk.get_num_retained(), 1)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.get_min_item(), 1L)
    assert_eq(sk.get_max_item(), 1L)
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), 1L)
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), 1L)
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), 1L)
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), 1L)
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 1L)
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), 1L)
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), 1L)
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), 1L)
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), 1L)
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), 1L)
    assert_eq(sk.get_rank(1L, criteria=Inclusive), 1.0)
    assert_eq(sk.get_rank(1L, criteria=Exclusive), 0.0)
  }
  {
    let sk = @kll_sketch.KllLongsSketch::from_bytes(
      Bytes::from_array([
        b'\x05', b'\x01', b'\x0F', b'\x00', b'\xC8', b'\x00', b'\x08', b'\x00', b'\x0A',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x00',
        b'\x01', b'\x00', b'\xBE', b'\x00', b'\x00', b'\x00', b'\x01', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x0A', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x0A', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x09', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x08', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x07', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x06', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x05',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x04', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x03', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x02', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00', b'\x00', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00',
        b'\x00', b'\x00', b'\x00',
      ]),
    )
    assert_eq(sk.get_k(), 200)
    assert_eq(sk.get_n(), 10L)
    assert_eq(sk.get_num_retained(), 10)
    assert_eq(sk.is_empty(), false)
    assert_eq(sk.get_min_item(), 1L)
    assert_eq(sk.get_max_item(), 10L)
    assert_eq(sk.get_quantile(0.0, criteria=Inclusive), 1L)
    assert_eq(sk.get_quantile(0.0, criteria=Exclusive), 1L)
    assert_eq(sk.get_quantile(0.25, criteria=Inclusive), 3L)
    assert_eq(sk.get_quantile(0.25, criteria=Exclusive), 3L)
    assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 5L)
    assert_eq(sk.get_quantile(0.5, criteria=Exclusive), 6L)
    assert_eq(sk.get_quantile(0.75, criteria=Inclusive), 8L)
    assert_eq(sk.get_quantile(0.75, criteria=Exclusive), 8L)
    assert_eq(sk.get_quantile(1.0, criteria=Inclusive), 10L)
    assert_eq(sk.get_quantile(1.0, criteria=Exclusive), 10L)
    assert_eq(sk.get_rank(5L, criteria=Inclusive), 0.5)
    assert_eq(sk.get_rank(5L, criteria=Exclusive), 0.4)
  }
  let sk = @kll_sketch.KllLongsSketch::from_bytes(
    Bytes::from_array([
      b'\x05', b'\x01', b'\x0F', b'\x00', b'\x32', b'\x00', b'\x08', b'\x00', b'\xE8',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x32', b'\x00',
      b'\x05', b'\x00', b'\x03', b'\x00', b'\x00', b'\x00', b'\x2D', b'\x00', b'\x00',
      b'\x00', b'\x34', b'\x00', b'\x00', b'\x00', b'\x34', b'\x00', b'\x00', b'\x00',
      b'\x5A', b'\x00', b'\x00', b'\x00', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xE8', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xE8', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xE7', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xE6', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE5',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE4', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE3', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xE2', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xE1', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xE0', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xDF', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xDE', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xDD', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xDC',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xDB', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xDA', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD9', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xD8', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xD7', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xD6', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xD5', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xD4', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD3',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD2', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD1', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD0', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xCF', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xCE', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xCD', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xCC', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xCB', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xCA',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC9', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC8', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC7', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xC6', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xC5', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xC4', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xC3', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xC2', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC1',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xBF', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xB1', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xB3', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xB5', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xB7', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xB9', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xBB', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xBD',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x06', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x05', b'\x02', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x95', b'\x02', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x9D', b'\x02', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xA5', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xAD', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xB5', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xBF', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC7',
      b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xCF', b'\x02',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xD7', b'\x02', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xDF', b'\x02', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xE7', b'\x02', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xEF', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xF7', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xFF', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x07', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x0F',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x17', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x1F', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x27', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x2F', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x37', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x3F', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x48', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x50', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x58',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x68', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x6F', b'\x03', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x77', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x7F', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x88', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x8D', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x95', b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x9D',
      b'\x03', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xA5', b'\x03',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xAD', b'\x03', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x0E', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x1E', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x2E', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x3E', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x4E', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x5E', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x6D',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x7D', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x8D', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x9D', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xAD', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xBE', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xCE', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\xDE', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\xEE', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xFE',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x0E', b'\x01',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x1D', b'\x01', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x2E', b'\x01', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x3E', b'\x01', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x4E', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x5E', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x6E', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x7E', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x8D',
      b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x9D', b'\x01',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xAE', b'\x01', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xBF', b'\x01', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xCF', b'\x01', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xDF', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xF0', b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x15', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x26',
      b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x35', b'\x02',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x45', b'\x02', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x56', b'\x02', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x63', b'\x02', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x73', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x83', b'\x02', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00',
    ]),
  )
  assert_eq(sk.get_k(), 50)
  assert_eq(sk.get_n(), 1000L)
  assert_eq(sk.get_num_retained(), 127)
  assert_eq(sk.is_empty(), false)
  assert_eq(sk.get_min_item(), 1L)
  assert_eq(sk.get_max_item(), 1000L)
  assert_eq(sk.get_quantile(0.0, criteria=Inclusive), 1L)
  assert_eq(sk.get_quantile(0.0, criteria=Exclusive), 1L)
  assert_eq(sk.get_quantile(0.25, criteria=Inclusive), 254L)
  assert_eq(sk.get_quantile(0.25, criteria=Exclusive), 254L)
  assert_eq(sk.get_quantile(0.5, criteria=Inclusive), 496L)
  assert_eq(sk.get_quantile(0.5, criteria=Exclusive), 496L)
  assert_eq(sk.get_quantile(0.75, criteria=Inclusive), 751L)
  assert_eq(sk.get_quantile(0.75, criteria=Exclusive), 751L)
  assert_eq(sk.get_quantile(1.0, criteria=Inclusive), 1000L)
  assert_eq(sk.get_quantile(1.0, criteria=Exclusive), 1000L)
  assert_eq(sk.get_rank(500L, criteria=Inclusive), 0.504)
  assert_eq(sk.get_rank(500L, criteria=Exclusive), 0.504)
}

///|
test "interop: Java -> MoonBit serVer=3 updatable format" {
  let d_empty = @kll_sketch.KllDoublesSketch::from_bytes(
    Bytes::from_array([
      b'\x05', b'\x03', b'\x0F', b'\x00', b'\x14', b'\x00', b'\x08', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x14', b'\x00',
      b'\x01', b'\x00', b'\x14', b'\x00', b'\x00', b'\x00', b'\x14', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF8', b'\x7F',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF8', b'\x7F', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
    ]),
  )
  assert_eq(d_empty.is_empty(), true)
  assert_eq(d_empty.get_k(), 20)

  let d_full = @kll_sketch.KllDoublesSketch::from_bytes(
    Bytes::from_array([
      b'\x05', b'\x03', b'\x0F', b'\x00', b'\x14', b'\x00', b'\x08', b'\x00', b'\x64',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x14', b'\x00',
      b'\x03', b'\x00', b'\x08', b'\x00', b'\x00', b'\x00', b'\x14', b'\x00', b'\x00',
      b'\x00', b'\x14', b'\x00', b'\x00', b'\x00', b'\x2A', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xF0', b'\x3F', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x59', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x58', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xC0', b'\x57', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x80', b'\x57', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x40', b'\x57', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x57', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x56',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x56', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x56', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x59', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xC0', b'\x58', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x80', b'\x58', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x40', b'\x58', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x58', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0',
      b'\x57', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x57',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x40', b'\x57', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x57', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\xC0', b'\x56', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x80', b'\x56', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x40', b'\x56', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x14', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x22', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x2A', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x31',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x36', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x3A', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x3E', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x41', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x43', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x45', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x80', b'\x45', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80',
      b'\x47', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x49',
      b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x4B', b'\x40',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x4D', b'\x40', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x80', b'\x4F', b'\x40', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\xC0', b'\x50', b'\x40', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\xC0', b'\x51', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x53', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x54', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x55', b'\x40', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x56',
      b'\x40',
    ]),
  )
  assert_eq(d_full.get_k(), 20)
  assert_eq(d_full.get_n(), 100L)
  assert_eq(d_full.get_num_retained(), 34)
  assert_eq(d_full.get_min_item(), 1.0)
  assert_eq(d_full.get_max_item(), 100.0)
  assert_eq(d_full.get_quantile(0.5, criteria=Inclusive), 51.0)
  assert_eq(d_full.get_rank(50.0, criteria=Exclusive), 0.48)

  let l_full = @kll_sketch.KllLongsSketch::from_bytes(
    Bytes::from_array([
      b'\x05', b'\x03', b'\x0F', b'\x00', b'\x14', b'\x00', b'\x08', b'\x00', b'\x64',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x14', b'\x00',
      b'\x03', b'\x00', b'\x08', b'\x00', b'\x00', b'\x00', b'\x14', b'\x00', b'\x00',
      b'\x00', b'\x14', b'\x00', b'\x00', b'\x00', b'\x2A', b'\x00', b'\x00', b'\x00',
      b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x64',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x5F', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x5E', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x5D', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x5C', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x5B', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x5A', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x59', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x64',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x63', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x62', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x61', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x60', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x5F', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x5E', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x5D', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x5C', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x5B',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x5A', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x59', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x03', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x07', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x0B', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x0F', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x13', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x18', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x1C',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x20', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x24', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x28', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x2B', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x2F', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x33', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x37', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x3B', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x3F',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x43', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x47', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x4C', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x00', b'\x50', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x00', b'\x54', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00', b'\x00', b'\x58', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
      b'\x00',
    ]),
  )
  assert_eq(l_full.get_k(), 20)
  assert_eq(l_full.get_n(), 100L)
  assert_eq(l_full.get_num_retained(), 34)
  assert_eq(l_full.get_min_item(), 1L)
  assert_eq(l_full.get_max_item(), 100L)
  assert_eq(l_full.get_quantile(0.5, criteria=Inclusive), 51L)
}
