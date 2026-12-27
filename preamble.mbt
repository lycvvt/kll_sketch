///|
const PREAMBLE_INTS_EMPTY_SINGLE : Int32 = 2

///|
const PREAMBLE_INTS_FULL : Int32 = 5

///|
const SERIAL_VERSION_EMPTY_FULL : Int32 = 1

///|
const SERIAL_VERSION_SINGLE : Int32 = 2

///|
const SERIAL_VERSION_UPDATABLE : Int32 = 3

///|
const KLL_FAMILY_ID : Int32 = 15

///|
const DATA_START_SINGLE_ITEM : Int32 = 8

///|
const DATA_START_FULL : Int32 = 20

///|
const EMPTY_BIT_MASK : Int32 = 1

///|
const LEVEL_ZERO_SORTED_BIT_MASK : Int32 = 2

///|
const SINGLE_ITEM_BIT_MASK : Int32 = 4

///|
priv enum SketchStructure {
  CompactEmpty
  CompactSingle
  CompactFull
  Updatable
}

///|
priv struct ValidatedImage {
  structure : SketchStructure
  k : Int32
  m : Int32
  min_k : Int32
  n : Int64
  num_levels : Int32
  is_level_zero_sorted : Bool
  levels : Array[Int32]
  data_offset : Int32
}

///|
fn read_u8(bytes : Bytes, offset : Int32) -> Int32 {
  bytes[offset].to_int()
}

///|
fn read_u16_le(bytes : Bytes, offset : Int32) -> Int32 {
  bytes[offset].to_int() | (bytes[offset + 1].to_int() << 8)
}

///|
fn read_i32_le(bytes : Bytes, offset : Int32) -> Int32 {
  bytes[offset].to_int() |
  (bytes[offset + 1].to_int() << 8) |
  (bytes[offset + 2].to_int() << 16) |
  (bytes[offset + 3].to_int() << 24)
}

///|
fn read_u32_le(bytes : Bytes, offset : Int32) -> UInt32 {
  bytes[offset].to_uint() |
  (bytes[offset + 1].to_uint() << 8) |
  (bytes[offset + 2].to_uint() << 16) |
  (bytes[offset + 3].to_uint() << 24)
}

///|
fn read_u64_le(bytes : Bytes, offset : Int32) -> UInt64 {
  let lo = read_u32_le(bytes, offset).to_uint64()
  let hi = read_u32_le(bytes, offset + 4).to_uint64()
  lo | (hi << 32)
}

///|
fn read_i64_le(bytes : Bytes, offset : Int32) -> Int64 {
  read_u64_le(bytes, offset).reinterpret_as_int64()
}

///|
fn read_f64_le(bytes : Bytes, offset : Int32) -> Double {
  read_u64_le(bytes, offset).reinterpret_as_double()
}

///|
fn read_f32_le(bytes : Bytes, offset : Int32) -> Float {
  Float::reinterpret_from_uint(read_u32_le(bytes, offset))
}

///|
fn push_u8(buf : FixedArray[Byte], offset : Int32, v : Int32) -> Unit {
  buf[offset] = (v & 0xFF).to_byte()
}

///|
fn push_u16_le(buf : FixedArray[Byte], offset : Int32, v : Int32) -> Unit {
  buf[offset] = (v & 0xFF).to_byte()
  buf[offset + 1] = ((v >> 8) & 0xFF).to_byte()
}

///|
fn push_i32_le(buf : FixedArray[Byte], offset : Int32, v : Int32) -> Unit {
  buf[offset] = (v & 0xFF).to_byte()
  buf[offset + 1] = ((v >> 8) & 0xFF).to_byte()
  buf[offset + 2] = ((v >> 16) & 0xFF).to_byte()
  buf[offset + 3] = ((v >> 24) & 0xFF).to_byte()
}

///|
fn push_u32_le(buf : FixedArray[Byte], offset : Int32, v : UInt32) -> Unit {
  buf[offset] = (v & 0xFFU).to_byte()
  buf[offset + 1] = ((v >> 8) & 0xFFU).to_byte()
  buf[offset + 2] = ((v >> 16) & 0xFFU).to_byte()
  buf[offset + 3] = ((v >> 24) & 0xFFU).to_byte()
}

///|
fn push_u64_le(buf : FixedArray[Byte], offset : Int32, v : UInt64) -> Unit {
  push_u32_le(buf, offset, (v & 0xFFFFFFFFUL).to_uint())
  push_u32_le(buf, offset + 4, ((v >> 32) & 0xFFFFFFFFUL).to_uint())
}

///|
fn push_i64_le(buf : FixedArray[Byte], offset : Int32, v : Int64) -> Unit {
  push_u64_le(buf, offset, v.reinterpret_as_uint64())
}

///|
fn push_f64_le(buf : FixedArray[Byte], offset : Int32, v : Double) -> Unit {
  push_u64_le(buf, offset, v.reinterpret_as_uint64())
}

///|
fn push_f32_le(buf : FixedArray[Byte], offset : Int32, v : Float) -> Unit {
  push_u32_le(buf, offset, v.reinterpret_as_uint())
}

///|
/// Validates a KLL compact (`serVer = 1/2`) or updatable (`serVer = 3`) binary image
/// according to Apache DataSketches KLL wire format rules.
/// Rejects truncated images, trailing extra bytes, invalid preamble fields, flag conflicts,
/// invalid levels, and `n`/weight mismatches.
fn validate_compact_image(
  bytes : Bytes,
  item_bytes : Int32,
) -> ValidatedImage raise KllError {
  let len = bytes.length()
  if len < 8 {
    raise KllError::CorruptImage(
      "KLL image must be at least 8 bytes, got \{len}",
    )
  }
  let pre_ints = read_u8(bytes, 0)
  let ser_ver = read_u8(bytes, 1)
  let family_id = read_u8(bytes, 2)
  let flags = read_u8(bytes, 3)
  let k = read_u16_le(bytes, 4)
  let m = read_u8(bytes, 6)

  if family_id != KLL_FAMILY_ID {
    raise KllError::CorruptImage(
      "Invalid familyId: expected \{KLL_FAMILY_ID} (KLL), got \{family_id}",
    )
  }

  let structure = if pre_ints == PREAMBLE_INTS_FULL &&
    ser_ver == SERIAL_VERSION_UPDATABLE {
    SketchStructure::Updatable
  } else if pre_ints == PREAMBLE_INTS_EMPTY_SINGLE &&
    ser_ver == SERIAL_VERSION_EMPTY_FULL {
    SketchStructure::CompactEmpty
  } else if pre_ints == PREAMBLE_INTS_EMPTY_SINGLE &&
    ser_ver == SERIAL_VERSION_SINGLE {
    SketchStructure::CompactSingle
  } else if pre_ints == PREAMBLE_INTS_FULL &&
    ser_ver == SERIAL_VERSION_EMPTY_FULL {
    SketchStructure::CompactFull
  } else {
    raise KllError::CorruptImage(
      "Invalid preamble combination: preInts=\{pre_ints}, serVer=\{ser_ver}",
    )
  }

  check_m(m)
  check_k(k)

  if (flags & 0xF8) != 0 {
    raise KllError::CorruptImage(
      "Invalid reserved flag bits set in preamble: flags=\{flags}",
    )
  }
  let empty_flag = (flags & EMPTY_BIT_MASK) != 0
  let level0_sorted_flag = (flags & LEVEL_ZERO_SORTED_BIT_MASK) != 0
  let single_item_flag = (flags & SINGLE_ITEM_BIT_MASK) != 0

  match structure {
    CompactEmpty => {
      if !empty_flag {
        raise KllError::CorruptImage(
          "Compact empty sketch must have EMPTY flag set",
        )
      }
      if single_item_flag {
        raise KllError::CorruptImage(
          "Compact empty sketch must not have SINGLE_ITEM flag set",
        )
      }
      if len != DATA_START_SINGLE_ITEM {
        raise KllError::CorruptImage(
          "Compact empty sketch must be exactly \{DATA_START_SINGLE_ITEM} bytes, got \{len}",
        )
      }
      {
        structure,
        k,
        m,
        min_k: k,
        n: 0L,
        num_levels: 1,
        is_level_zero_sorted: level0_sorted_flag,
        levels: [k, k],
        data_offset: DATA_START_SINGLE_ITEM,
      }
    }
    CompactSingle => {
      if empty_flag {
        raise KllError::CorruptImage(
          "Compact single-item sketch must not have EMPTY flag set",
        )
      }
      if !single_item_flag {
        raise KllError::CorruptImage(
          "Compact single-item sketch must have SINGLE_ITEM flag set",
        )
      }
      let expected_len = DATA_START_SINGLE_ITEM + item_bytes
      if len != expected_len {
        raise KllError::CorruptImage(
          "Compact single-item sketch must be exactly \{expected_len} bytes, got \{len}",
        )
      }
      {
        structure,
        k,
        m,
        min_k: k,
        n: 1L,
        num_levels: 1,
        is_level_zero_sorted: level0_sorted_flag,
        levels: [k - 1, k],
        data_offset: DATA_START_SINGLE_ITEM,
      }
    }
    CompactFull => {
      if empty_flag {
        raise KllError::CorruptImage(
          "Compact full sketch must not have EMPTY flag set",
        )
      }
      if len < DATA_START_FULL {
        raise KllError::CorruptImage(
          "Compact full sketch preamble truncated: expected at least \{DATA_START_FULL} bytes, got \{len}",
        )
      }
      let n = read_i64_le(bytes, 8)
      let min_k = read_u16_le(bytes, 16)
      let num_levels = read_u8(bytes, 18)

      if min_k < MIN_K || min_k > k {
        raise KllError::CorruptImage(
          "Invalid minK in preamble: \{min_k} (must be in [\{MIN_K}, \{k}])",
        )
      }
      if num_levels < 1 || num_levels > MAX_NUM_LEVELS {
        raise KllError::CorruptImage(
          "Invalid numLevels: expected 1..\{MAX_NUM_LEVELS}, got \{num_levels}",
        )
      }
      let levels_end = DATA_START_FULL + num_levels * 4
      if levels_end > len {
        raise KllError::CorruptImage(
          "Image truncated inside levels array: needed \{levels_end} bytes, got \{len}",
        )
      }
      let levels = Array::make(num_levels + 1, 0)
      for i = 0; i < num_levels; i = i + 1 {
        levels[i] = read_i32_le(bytes, DATA_START_FULL + i * 4)
      }
      let capacity_items = compute_total_item_capacity(k, m, num_levels)
      levels[num_levels] = capacity_items

      if levels[0] < 0 {
        raise KllError::CorruptImage(
          "Invalid levels array: levels[0] = \{levels[0]} is negative",
        )
      }
      for i = 0; i < num_levels; i = i + 1 {
        if levels[i] > levels[i + 1] {
          raise KllError::CorruptImage(
            "Invalid levels array: levels[\{i}] (\{levels[i]}) > levels[\{i + 1}] (\{levels[i + 1]})",
          )
        }
      }

      let retained_items = levels[num_levels] - levels[0]
      let expected_bytes = levels_end + (retained_items + 2) * item_bytes
      if len != expected_bytes {
        raise KllError::CorruptImage(
          "Invalid image size: expected \{expected_bytes} bytes, got \{len}",
        )
      }

      if n < 0L || n < retained_items.to_int64() {
        raise KllError::CorruptImage(
          "Invalid n (\{n}): must be >= retained items (\{retained_items})",
        )
      }
      if retained_items == 0 {
        raise KllError::CorruptImage(
          "Invalid compact full sketch: retains 0 items (n=\{n})",
        )
      }
      if !weights_match_n(levels, num_levels, n) {
        raise KllError::CorruptImage(
          "Invalid n (\{n}): does not equal total weight of retained items",
        )
      }
      if single_item_flag && n != 1L {
        raise KllError::CorruptImage(
          "Compact full sketch has SINGLE_ITEM flag set with n=\{n}",
        )
      }

      {
        structure,
        k,
        m,
        min_k,
        n,
        num_levels,
        is_level_zero_sorted: level0_sorted_flag,
        levels,
        data_offset: levels_end,
      }
    }
    Updatable => {
      if len < DATA_START_FULL {
        raise KllError::CorruptImage(
          "Updatable sketch preamble truncated: expected at least \{DATA_START_FULL} bytes, got \{len}",
        )
      }
      let n = read_i64_le(bytes, 8)
      let min_k = read_u16_le(bytes, 16)
      let num_levels = read_u8(bytes, 18)

      if min_k < MIN_K || min_k > k {
        raise KllError::CorruptImage(
          "Invalid minK in preamble: \{min_k} (must be in [\{MIN_K}, \{k}])",
        )
      }
      if num_levels < 1 || num_levels > MAX_NUM_LEVELS {
        raise KllError::CorruptImage(
          "Invalid numLevels: expected 1..\{MAX_NUM_LEVELS}, got \{num_levels}",
        )
      }
      let levels_end = DATA_START_FULL + (num_levels + 1) * 4
      if levels_end > len {
        raise KllError::CorruptImage(
          "Image truncated inside updatable levels array: needed \{levels_end} bytes, got \{len}",
        )
      }
      let levels = Array::make(num_levels + 1, 0)
      for i = 0; i <= num_levels; i = i + 1 {
        levels[i] = read_i32_le(bytes, DATA_START_FULL + i * 4)
      }
      let capacity_items = compute_total_item_capacity(k, m, num_levels)
      if levels[num_levels] != capacity_items {
        raise KllError::CorruptImage(
          "Invalid updatable levels capacity: got \{levels[num_levels]}, expected \{capacity_items}",
        )
      }
      if levels[0] < 0 {
        raise KllError::CorruptImage(
          "Invalid levels array: levels[0] = \{levels[0]} is negative",
        )
      }
      for i = 0; i < num_levels; i = i + 1 {
        if levels[i] > levels[i + 1] {
          raise KllError::CorruptImage(
            "Invalid levels array: levels[\{i}] (\{levels[i]}) > levels[\{i + 1}] (\{levels[i + 1]})",
          )
        }
      }

      let expected_bytes = levels_end + (capacity_items + 2) * item_bytes
      if len != expected_bytes {
        raise KllError::CorruptImage(
          "Invalid updatable image size: expected \{expected_bytes} bytes, got \{len}",
        )
      }

      let retained_items = levels[num_levels] - levels[0]
      if n < 0L || n < retained_items.to_int64() {
        raise KllError::CorruptImage(
          "Invalid n (\{n}): must be >= retained items (\{retained_items})",
        )
      }
      if retained_items == 0 && n > 0L {
        raise KllError::CorruptImage(
          "Invalid updatable sketch: retains 0 items with n=\{n}",
        )
      }
      if empty_flag && n > 0L {
        raise KllError::CorruptImage(
          "Updatable sketch has EMPTY flag set with non-zero n=\{n}",
        )
      }
      if single_item_flag && n != 1L {
        raise KllError::CorruptImage(
          "Updatable sketch has SINGLE_ITEM flag set with n=\{n}",
        )
      }
      if !weights_match_n(levels, num_levels, n) {
        raise KllError::CorruptImage(
          "Invalid n (\{n}): does not equal total weight of retained items",
        )
      }
      if single_item_flag && n != 1L {
        raise KllError::CorruptImage(
          "Compact full sketch has SINGLE_ITEM flag set with n=\{n}",
        )
      }

      {
        structure,
        k,
        m,
        min_k,
        n,
        num_levels,
        is_level_zero_sorted: level0_sorted_flag,
        levels,
        data_offset: levels_end,
      }
    }
  }
}
