///|
/// On-heap Apache DataSketches KLL Quantiles Sketch for 64-bit signed `Int64` values.
pub struct KllLongsSketch {
  k : Int32
  m : Int32
  mut n : Int64
  mut min_k : Int32
  mut is_level_zero_sorted : Bool
  mut min_item : Int64
  mut max_item : Int64
  mut levels : Array[Int32]
  mut items : Array[Int64]
  mut rng_state : UInt64
  mut sv_valid : Bool
  mut sv_quantiles : Array[Int64]
  mut sv_cum_weights : Array[Int64]
}

///|
/// Creates a new empty `KllLongsSketch` with accuracy parameter `k` (default `200`, valid range `[8, 65535]`).
pub fn KllLongsSketch::new(
  k~ : Int32 = DEFAULT_K,
) -> KllLongsSketch raise KllError {
  KllLongsSketch::new_with_seed(k~, DEFAULT_RNG_SEED)
}

///|
/// Creates a new empty `KllLongsSketch` with an explicit compaction PRNG `seed` for deterministic runs.
pub fn KllLongsSketch::new_with_seed(
  k~ : Int32 = DEFAULT_K,
  seed : UInt64,
) -> KllLongsSketch raise KllError {
  check_k(k)
  let rng_state = if seed == 0UL { DEFAULT_RNG_SEED } else { seed }
  {
    k,
    m: DEFAULT_M,
    n: 0L,
    min_k: k,
    is_level_zero_sorted: false,
    min_item: @int64.MAX_VALUE,
    max_item: @int64.MIN_VALUE,
    levels: [k, k],
    items: [],
    rng_state,
    sv_valid: false,
    sv_quantiles: [],
    sv_cum_weights: [],
  }
}

///|
/// Deserializes a `KllLongsSketch` from its Apache DataSketches compact little-endian binary format.
/// Supports compact empty (`preInts=2, serVer=1`), compact single-item (`preInts=2, serVer=2`),
/// and compact full (`preInts=5, serVer=1`) images.
pub fn KllLongsSketch::from_bytes(
  bytes : Bytes,
) -> KllLongsSketch raise KllError {
  let info = validate_compact_image(bytes, 8)
  match info.structure {
    CompactEmpty =>
      {
        k: info.k,
        m: info.m,
        n: 0L,
        min_k: info.min_k,
        is_level_zero_sorted: info.is_level_zero_sorted,
        min_item: @int64.MAX_VALUE,
        max_item: @int64.MIN_VALUE,
        levels: info.levels,
        items: [],
        rng_state: DEFAULT_RNG_SEED,
        sv_valid: false,
        sv_quantiles: [],
        sv_cum_weights: [],
      }
    CompactSingle => {
      let item = read_i64_le(bytes, info.data_offset)
      let items = Array::make(info.k, 0L)
      items[info.k - 1] = item
      {
        k: info.k,
        m: info.m,
        n: 1L,
        min_k: info.min_k,
        is_level_zero_sorted: info.is_level_zero_sorted,
        min_item: item,
        max_item: item,
        levels: info.levels,
        items,
        rng_state: DEFAULT_RNG_SEED,
        sv_valid: false,
        sv_quantiles: [],
        sv_cum_weights: [],
      }
    }
    CompactFull => {
      let mut offset = info.data_offset
      let min_item = read_i64_le(bytes, offset)
      offset = offset + 8
      let max_item = read_i64_le(bytes, offset)
      offset = offset + 8
      if min_item > max_item {
        raise KllError::CorruptImage(
          "Compact full long sketch has minItem (\{min_item}) > maxItem (\{max_item})",
        )
      }
      if info.n == 1L && min_item != max_item {
        raise KllError::CorruptImage(
          "Compact full long sketch with n=1 must have minItem == maxItem",
        )
      }
      let capacity = info.levels[info.num_levels]
      let free_space = info.levels[0]
      let retained = capacity - free_space
      let items = Array::make(capacity, 0L)
      for i = 0; i < retained; i = i + 1 {
        let v = read_i64_le(bytes, offset)
        if v < min_item || v > max_item {
          raise KllError::CorruptImage(
            "Compact full long sketch item (\{v}) outside [minItem, maxItem] ([\{min_item}, \{max_item}])",
          )
        }
        items[free_space + i] = v
        offset = offset + 8
      }
      let check_start_lvl = if info.is_level_zero_sorted { 0 } else { 1 }
      for lvl = check_start_lvl; lvl < info.num_levels; lvl = lvl + 1 {
        let beg = info.levels[lvl]
        let end = info.levels[lvl + 1]
        for i = beg + 1; i < end; i = i + 1 {
          if items[i] < items[i - 1] {
            raise KllError::CorruptImage(
              "Compact full long sketch level \{lvl} is not sorted",
            )
          }
        }
      }
      {
        k: info.k,
        m: info.m,
        n: info.n,
        min_k: info.min_k,
        is_level_zero_sorted: info.is_level_zero_sorted,
        min_item,
        max_item,
        levels: info.levels,
        items,
        rng_state: DEFAULT_RNG_SEED,
        sv_valid: false,
        sv_quantiles: [],
        sv_cum_weights: [],
      }
    }
    Updatable => {
      if info.n == 0L {
        return {
          k: info.k,
          m: info.m,
          n: 0L,
          min_k: info.min_k,
          is_level_zero_sorted: false,
          min_item: @int64.MAX_VALUE,
          max_item: @int64.MIN_VALUE,
          levels: [info.k, info.k],
          items: [],
          rng_state: DEFAULT_RNG_SEED,
          sv_valid: false,
          sv_quantiles: [],
          sv_cum_weights: [],
        }
      }
      let mut offset = info.data_offset
      let min_item = read_i64_le(bytes, offset)
      offset = offset + 8
      let max_item = read_i64_le(bytes, offset)
      offset = offset + 8
      if min_item > max_item {
        raise KllError::CorruptImage(
          "Updatable long sketch has minItem (\{min_item}) > maxItem (\{max_item})",
        )
      }
      if info.n == 1L && min_item != max_item {
        raise KllError::CorruptImage(
          "Updatable long sketch with n=1 must have minItem == maxItem",
        )
      }
      let capacity = info.levels[info.num_levels]
      let free_space = info.levels[0]
      let retained = capacity - free_space
      let items = Array::make(capacity, 0L)
      offset = offset + free_space * 8
      for i = 0; i < retained; i = i + 1 {
        let v = read_i64_le(bytes, offset)
        if v < min_item || v > max_item {
          raise KllError::CorruptImage(
            "Updatable long sketch item (\{v}) outside [minItem, maxItem]",
          )
        }
        items[free_space + i] = v
        offset = offset + 8
      }
      let check_start_lvl = if info.is_level_zero_sorted { 0 } else { 1 }
      for lvl = check_start_lvl; lvl < info.num_levels; lvl = lvl + 1 {
        let beg = info.levels[lvl]
        let end = info.levels[lvl + 1]
        for i = beg + 1; i < end; i = i + 1 {
          if items[i] < items[i - 1] {
            raise KllError::CorruptImage(
              "Updatable long sketch level \{lvl} is not sorted",
            )
          }
        }
      }
      {
        k: info.k,
        m: info.m,
        n: info.n,
        min_k: info.min_k,
        is_level_zero_sorted: info.is_level_zero_sorted,
        min_item,
        max_item,
        levels: info.levels,
        items,
        rng_state: DEFAULT_RNG_SEED,
        sv_valid: false,
        sv_quantiles: [],
        sv_cum_weights: [],
      }
    }
  }
}

///|
/// Serializes this sketch into Apache DataSketches compact little-endian binary format.
pub fn KllLongsSketch::to_bytes(self : KllLongsSketch) -> Bytes {
  let total_bytes = self.get_serialized_size_bytes()
  let buf = FixedArray::make(total_bytes, b'\x00')
  let flags = (if self.is_empty() { EMPTY_BIT_MASK } else { 0 }) |
    (if self.is_level_zero_sorted { LEVEL_ZERO_SORTED_BIT_MASK } else { 0 }) |
    (if self.n == 1L { SINGLE_ITEM_BIT_MASK } else { 0 })

  if self.n == 0L {
    push_u8(buf, 0, PREAMBLE_INTS_EMPTY_SINGLE)
    push_u8(buf, 1, SERIAL_VERSION_EMPTY_FULL)
    push_u8(buf, 2, KLL_FAMILY_ID)
    push_u8(buf, 3, flags)
    push_u16_le(buf, 4, self.k)
    push_u8(buf, 6, self.m)
    return Bytes::from_array(buf)
  }

  if self.n == 1L {
    push_u8(buf, 0, PREAMBLE_INTS_EMPTY_SINGLE)
    push_u8(buf, 1, SERIAL_VERSION_SINGLE)
    push_u8(buf, 2, KLL_FAMILY_ID)
    push_u8(buf, 3, flags)
    push_u16_le(buf, 4, self.k)
    push_u8(buf, 6, self.m)
    push_i64_le(buf, DATA_START_SINGLE_ITEM, self.items[self.levels[0]])
    return Bytes::from_array(buf)
  }

  let num_levels = self.get_num_levels()
  push_u8(buf, 0, PREAMBLE_INTS_FULL)
  push_u8(buf, 1, SERIAL_VERSION_EMPTY_FULL)
  push_u8(buf, 2, KLL_FAMILY_ID)
  push_u8(buf, 3, flags)
  push_u16_le(buf, 4, self.k)
  push_u8(buf, 6, self.m)
  push_i64_le(buf, 8, self.n)
  push_u16_le(buf, 16, self.min_k)
  push_u8(buf, 18, num_levels)

  let mut offset = DATA_START_FULL
  for i = 0; i < num_levels; i = i + 1 {
    push_i32_le(buf, offset, self.levels[i])
    offset = offset + 4
  }
  push_i64_le(buf, offset, self.min_item)
  offset = offset + 8
  push_i64_le(buf, offset, self.max_item)
  offset = offset + 8

  let start = self.levels[0]
  let end = self.levels[num_levels]
  for i = start; i < end; i = i + 1 {
    push_i64_le(buf, offset, self.items[i])
    offset = offset + 8
  }
  Bytes::from_array(buf)
}

///|
/// Serializes this sketch into Apache DataSketches updatable little-endian binary format (`serVer = 3`).
pub fn KllLongsSketch::to_updatable_bytes(self : KllLongsSketch) -> Bytes {
  let num_levels = self.get_num_levels()
  let capacity = self.levels[num_levels]
  let total_bytes = DATA_START_FULL + (num_levels + 1) * 4 + (capacity + 2) * 8
  let buf = FixedArray::make(total_bytes, b'\x00')
  let flags = (if self.is_empty() { EMPTY_BIT_MASK } else { 0 }) |
    (if self.is_level_zero_sorted { LEVEL_ZERO_SORTED_BIT_MASK } else { 0 }) |
    (if self.n == 1L { SINGLE_ITEM_BIT_MASK } else { 0 })
  push_u8(buf, 0, PREAMBLE_INTS_FULL)
  push_u8(buf, 1, SERIAL_VERSION_UPDATABLE)
  push_u8(buf, 2, KLL_FAMILY_ID)
  push_u8(buf, 3, flags)
  push_u16_le(buf, 4, self.k)
  push_u8(buf, 6, self.m)
  push_i64_le(buf, 8, self.n)
  push_u16_le(buf, 16, self.min_k)
  push_u8(buf, 18, num_levels)

  let mut offset = DATA_START_FULL
  for i = 0; i <= num_levels; i = i + 1 {
    push_i32_le(buf, offset, self.levels[i])
    offset = offset + 4
  }
  push_i64_le(buf, offset, self.min_item)
  offset = offset + 8
  push_i64_le(buf, offset, self.max_item)
  offset = offset + 8
  if self.items.length() > 0 {
    for i = 0; i < capacity; i = i + 1 {
      push_i64_le(buf, offset, self.items[i])
      offset = offset + 8
    }
  }
  Bytes::from_array(buf)
}

///|
fn KllLongsSketch::ensure_capacity(self : KllLongsSketch) -> Unit {
  if self.items.length() == 0 {
    self.items = Array::make(self.k, 0L)
  }
}

///|
/// Updates the sketch with a single `Int64` value.
pub fn KllLongsSketch::update(self : KllLongsSketch, item : Int64) -> Unit {
  if self.n == @int64.MAX_VALUE {
    return
  }
  self.ensure_capacity()
  self.update_internal(item)
  self.sv_valid = false
}

///|
/// Updates the sketch with all elements in `items`.
pub fn KllLongsSketch::update_all(
  self : KllLongsSketch,
  items : Array[Int64],
) -> Unit raise KllError {
  self.update_slice(items, 0, items.length())
}

///|
/// Updates the sketch with `length` elements from `items` starting at `offset`.
pub fn KllLongsSketch::update_slice(
  self : KllLongsSketch,
  items : Array[Int64],
  offset : Int32,
  length : Int32,
) -> Unit raise KllError {
  if offset < 0 || length < 0 || offset > items.length() - length {
    raise KllError::InvalidArgument(
      "Invalid slice bounds: offset=\{offset}, length=\{length}, array_len=\{items.length()}",
    )
  }
  if length == 0 {
    return
  }
  check_n_increase(self.n, length.to_int64())
  self.ensure_capacity()
  if self.n == 0L {
    self.min_item = items[offset]
    self.max_item = items[offset]
  }
  let mut count = 0
  while count < length {
    if self.levels[0] == 0 {
      self.compress_while_updating()
    }
    let space_needed = length - count
    let free_space = self.levels[0]
    let to_copy = if space_needed < free_space {
      space_needed
    } else {
      free_space
    }
    let dst_offset = free_space - to_copy
    let src_offset = offset + count
    for i = 0; i < to_copy; i = i + 1 {
      let v = items[src_offset + i]
      self.items[dst_offset + i] = v
      if v < self.min_item {
        self.min_item = v
      }
      if v > self.max_item {
        self.max_item = v
      }
    }
    count = count + to_copy
    self.n = self.n + to_copy.to_int64()
    self.levels[0] = dst_offset
  }
  self.is_level_zero_sorted = false
  self.sv_valid = false
}

///|
/// Updates the sketch with `item` repeated `weight` times (`weight >= 1`).
pub fn KllLongsSketch::update_weighted(
  self : KllLongsSketch,
  item : Int64,
  weight : Int64,
) -> Unit raise KllError {
  if weight < 1L {
    raise KllError::InvalidArgument("Weight must be >= 1, got \{weight}")
  }
  check_n_increase(self.n, weight)
  self.ensure_capacity()
  if weight == 1L {
    self.update_internal(item)
  } else if weight < self.levels[0].to_int64() {
    let count = weight.to_int()
    for i = 0; i < count; i = i + 1 {
      self.update_internal(item)
    }
  } else {
    let tmp_levels = create_levels_array_for_weight(weight)
    let tmp_items = Array::make(tmp_levels[tmp_levels.length() - 1], item)
    let tmp : KllLongsSketch = {
      k: self.k,
      m: self.m,
      n: weight,
      min_k: self.k,
      is_level_zero_sorted: false,
      min_item: item,
      max_item: item,
      levels: tmp_levels,
      items: tmp_items,
      rng_state: DEFAULT_RNG_SEED,
      sv_valid: false,
      sv_quantiles: [],
      sv_cum_weights: [],
    }
    self.merge(tmp)
  }
  self.sv_valid = false
}

///|
fn KllLongsSketch::update_internal(self : KllLongsSketch, item : Int64) -> Unit {
  let mut free_space = self.levels[0]
  if free_space == 0 {
    self.compress_while_updating()
    free_space = self.levels[0]
  }
  if self.n == 0L {
    self.min_item = item
    self.max_item = item
  } else {
    if item < self.min_item {
      self.min_item = item
    }
    if item > self.max_item {
      self.max_item = item
    }
  }
  self.n = self.n + 1L
  self.is_level_zero_sorted = false
  let next_pos = free_space - 1
  self.levels[0] = next_pos
  self.items[next_pos] = item
}

///|
fn KllLongsSketch::add_empty_top_level(self : KllLongsSketch) -> Unit {
  let cur_num_levels = self.get_num_levels()
  let cur_total_cap = self.levels[cur_num_levels]
  let delta_cap = level_capacity(self.k, cur_num_levels + 1, 0, self.m)
  let new_total_cap = cur_total_cap + delta_cap
  let new_num_levels = cur_num_levels + 1

  let new_levels = Array::make(new_num_levels + 1, 0)
  for lvl = 0; lvl < new_num_levels; lvl = lvl + 1 {
    new_levels[lvl] = self.levels[lvl] + delta_cap
  }
  new_levels[new_num_levels] = new_total_cap

  let new_items = Array::make(new_total_cap, 0L)
  for i = 0; i < cur_total_cap; i = i + 1 {
    new_items[delta_cap + i] = self.items[i]
  }

  self.levels = new_levels
  self.items = new_items
}

///|
fn KllLongsSketch::compress_while_updating(self : KllLongsSketch) -> Unit {
  let level = find_level_to_compact(
    self.k,
    self.m,
    self.get_num_levels(),
    self.levels,
  )
  if level == self.get_num_levels() - 1 {
    self.add_empty_top_level()
  }
  let raw_beg = self.levels[level]
  let raw_end = self.levels[level + 1]
  let pop_above = self.levels[level + 2] - raw_end
  let raw_pop = raw_end - raw_beg
  let odd_pop = (raw_pop & 1) == 1
  let adj_beg = if odd_pop { raw_beg + 1 } else { raw_beg }
  let adj_pop = if odd_pop { raw_pop - 1 } else { raw_pop }
  let half_adj_pop = adj_pop / 2

  if level == 0 {
    sort_range_by(self.items, adj_beg, adj_beg + adj_pop, (a, b) => a < b)
  }
  if pop_above == 0 {
    let (bit, next_state) = next_rng_bit(self.rng_state)
    self.rng_state = next_state
    randomly_halve_up(self.items, adj_beg, adj_pop, bit)
  } else {
    let (bit, next_state) = next_rng_bit(self.rng_state)
    self.rng_state = next_state
    randomly_halve_down(self.items, adj_beg, adj_pop, bit)
    merge_sorted_by(
      self.items,
      adj_beg,
      half_adj_pop,
      self.items,
      raw_end,
      pop_above,
      self.items,
      adj_beg + half_adj_pop,
      (a, b) => a < b,
    )
  }

  self.levels[level + 1] = self.levels[level + 1] - half_adj_pop
  if odd_pop {
    self.levels[level] = self.levels[level + 1] - 1
    self.items[self.levels[level]] = self.items[raw_beg]
  } else {
    self.levels[level] = self.levels[level + 1]
  }

  if level > 0 {
    let src_start = self.levels[0]
    let amount = raw_beg - src_start
    for i = amount - 1; i >= 0; i = i - 1 {
      self.items[src_start + half_adj_pop + i] = self.items[src_start + i]
    }
  }
  for lvl = 0; lvl < level; lvl = lvl + 1 {
    self.levels[lvl] = self.levels[lvl] + half_adj_pop
  }
}

///|
/// Merges `other` into `self` without modifying `other`.
/// Raises `KllError::SelfMerge` if `self` and `other` are the same sketch instance.
pub fn KllLongsSketch::merge(
  self : KllLongsSketch,
  other : KllLongsSketch,
) -> Unit raise KllError {
  if physical_equal(self, other) {
    raise KllError::SelfMerge
  }
  if other.is_empty() {
    return
  }
  check_n_increase(self.n, other.n)

  let my_empty = self.is_empty()
  let my_min = self.min_item
  let my_max = self.max_item
  let my_min_k = self.min_k
  let final_n = self.n + other.n

  self.ensure_capacity()

  let other_num_levels = other.get_num_levels()
  let other_levels = other.levels
  let other_items = other.items

  for i = other_levels[0]; i < other_levels[1]; i = i + 1 {
    self.update_internal(other_items[i])
  }

  let my_cur_num_levels = self.get_num_levels()
  let my_cur_levels = self.levels
  let my_cur_items = self.items

  let mut my_new_levels = my_cur_levels
  let mut my_new_items = my_cur_items

  if other_num_levels > 1 {
    let tmp_space = self.get_num_retained() +
      num_retained_above_level_zero(other_num_levels, other_levels)
    let workbuf = Array::make(tmp_space, 0L)
    let provisional_num_levels = if my_cur_num_levels > other_num_levels {
      my_cur_num_levels
    } else {
      other_num_levels
    }
    let ub_n = ub_on_num_levels(final_n)
    let ub = if ub_n > provisional_num_levels {
      ub_n
    } else {
      provisional_num_levels
    }
    let worklevels = Array::make(ub + 2, 0)
    let outlevels = Array::make(ub + 2, 0)

    populate_work_arrays_by(
      workbuf,
      worklevels,
      provisional_num_levels,
      my_cur_num_levels,
      my_cur_levels,
      my_cur_items,
      other_num_levels,
      other_levels,
      other_items,
      (a, b) => a < b,
    )

    let (new_num_levels, target_item_count, cur_item_count, next_rng) = general_compress_by(
      self.k,
      self.m,
      provisional_num_levels,
      workbuf,
      worklevels,
      workbuf,
      outlevels,
      self.is_level_zero_sorted,
      self.rng_state,
      (a, b) => a < b,
      (a, b) => a < b,
    )
    self.rng_state = next_rng

    let free_space_at_bottom = target_item_count - cur_item_count
    let shift = free_space_at_bottom - outlevels[0]

    my_new_levels = Array::make(new_num_levels + 1, 0)
    for lvl = 0; lvl <= new_num_levels; lvl = lvl + 1 {
      my_new_levels[lvl] = outlevels[lvl] + shift
    }

    my_new_items = Array::make(target_item_count, 0L)
    let out_start = outlevels[0]
    for i = 0; i < cur_item_count; i = i + 1 {
      my_new_items[free_space_at_bottom + i] = workbuf[out_start + i]
    }
  }

  self.n = final_n
  if other.is_estimation_mode() {
    self.min_k = if my_min_k < other.min_k { my_min_k } else { other.min_k }
  }
  self.levels = my_new_levels
  self.items = my_new_items

  if my_empty {
    self.min_item = other.min_item
    self.max_item = other.max_item
  } else {
    self.min_item = if my_min < other.min_item {
      my_min
    } else {
      other.min_item
    }
    self.max_item = if my_max > other.max_item {
      my_max
    } else {
      other.max_item
    }
  }
  self.sv_valid = false
}

///|
/// Merges all sketches in `others` into `self` in order without modifying any source sketch.
pub fn KllLongsSketch::merge_all(
  self : KllLongsSketch,
  others : Array[KllLongsSketch],
) -> Unit raise KllError {
  for other in others {
    self.merge(other)
  }
}

///|
/// Returns a new sketch downsampled to accuracy parameter `new_k` (`8 <= new_k <= self.k`).
/// Leaves `self` unmodified.
pub fn KllLongsSketch::down_sample(
  self : KllLongsSketch,
  new_k : Int32,
) -> KllLongsSketch raise KllError {
  check_k(new_k)
  if new_k > self.k {
    raise KllError::InvalidArgument(
      "new_k (\{new_k}) must be <= current k (\{self.k})",
    )
  }
  let target = KllLongsSketch::new_with_seed(k=new_k, self.rng_state)
  target.merge(self)
  target
}

///|
/// Returns an upper bound on the compact serialized byte size of a `KllLongsSketch` for given `k` and `n`.
pub fn KllLongsSketch::max_serialized_size_bytes(
  k : Int32,
  n : Int64,
) -> Int32 raise KllError {
  max_compact_serialized_size_bytes(k, n, 8)
}

///|
/// Returns an independent deep copy of this sketch.
pub fn KllLongsSketch::copy(self : KllLongsSketch) -> KllLongsSketch {
  {
    k: self.k,
    m: self.m,
    n: self.n,
    min_k: self.min_k,
    is_level_zero_sorted: self.is_level_zero_sorted,
    min_item: self.min_item,
    max_item: self.max_item,
    levels: self.levels.copy(),
    items: self.items.copy(),
    rng_state: self.rng_state,
    sv_valid: self.sv_valid,
    sv_quantiles: self.sv_quantiles.copy(),
    sv_cum_weights: self.sv_cum_weights.copy(),
  }
}

///|
/// Resets this sketch to empty while preserving `k`.
pub fn KllLongsSketch::reset(self : KllLongsSketch) -> Unit {
  self.n = 0L
  self.min_k = self.k
  self.is_level_zero_sorted = false
  self.min_item = @int64.MAX_VALUE
  self.max_item = @int64.MIN_VALUE
  self.levels = [self.k, self.k]
  self.items = []
  self.sv_valid = false
}

///|
pub fn KllLongsSketch::get_k(self : KllLongsSketch) -> Int32 {
  self.k
}

///|
pub fn KllLongsSketch::get_min_k(self : KllLongsSketch) -> Int32 {
  self.min_k
}

///|
pub fn KllLongsSketch::get_m(self : KllLongsSketch) -> Int32 {
  self.m
}

///|
pub fn KllLongsSketch::get_n(self : KllLongsSketch) -> Int64 {
  self.n
}

///|
pub fn KllLongsSketch::get_num_levels(self : KllLongsSketch) -> Int32 {
  self.levels.length() - 1
}

///|
pub fn KllLongsSketch::get_num_retained(self : KllLongsSketch) -> Int32 {
  self.levels[self.get_num_levels()] - self.levels[0]
}

///|
pub fn KllLongsSketch::is_empty(self : KllLongsSketch) -> Bool {
  self.n == 0L
}

///|
pub fn KllLongsSketch::is_estimation_mode(self : KllLongsSketch) -> Bool {
  self.get_num_levels() > 1
}

///|
pub fn KllLongsSketch::is_level_zero_sorted(self : KllLongsSketch) -> Bool {
  self.is_level_zero_sorted
}

///|
pub fn KllLongsSketch::get_min_item(
  self : KllLongsSketch,
) -> Int64 raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.min_item
}

///|
pub fn KllLongsSketch::get_max_item(
  self : KllLongsSketch,
) -> Int64 raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.max_item
}

///|
pub fn KllLongsSketch::get_normalized_rank_error(
  self : KllLongsSketch,
  pmf : Bool,
) -> Double {
  get_normalized_rank_error(self.min_k, pmf)
}

///|
pub fn KllLongsSketch::get_rank_lower_bound(
  self : KllLongsSketch,
  rank : Double,
) -> Double {
  let bound = rank - self.get_normalized_rank_error(false)
  if bound < 0.0 {
    0.0
  } else if bound > 1.0 {
    1.0
  } else {
    bound
  }
}

///|
pub fn KllLongsSketch::get_rank_upper_bound(
  self : KllLongsSketch,
  rank : Double,
) -> Double {
  let bound = rank + self.get_normalized_rank_error(false)
  if bound < 0.0 {
    0.0
  } else if bound > 1.0 {
    1.0
  } else {
    bound
  }
}

///|
pub fn KllLongsSketch::get_quantile_lower_bound(
  self : KllLongsSketch,
  rank : Double,
) -> Int64 raise KllError {
  check_normalized_rank(rank)
  self.get_quantile(self.get_rank_lower_bound(rank))
}

///|
pub fn KllLongsSketch::get_quantile_upper_bound(
  self : KllLongsSketch,
  rank : Double,
) -> Int64 raise KllError {
  check_normalized_rank(rank)
  self.get_quantile(self.get_rank_upper_bound(rank))
}

///|
pub fn KllLongsSketch::get_serialized_size_bytes(
  self : KllLongsSketch,
) -> Int32 {
  if self.n == 0L {
    DATA_START_SINGLE_ITEM
  } else if self.n == 1L {
    DATA_START_SINGLE_ITEM + 8
  } else {
    DATA_START_FULL +
    self.get_num_levels() * 4 +
    16 +
    self.get_num_retained() * 8
  }
}

///|
fn KllLongsSketch::ensure_sorted_view(
  self : KllLongsSketch,
) -> Unit raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  if self.sv_valid {
    return
  }
  let src_num_levels = self.get_num_levels()
  if !self.is_level_zero_sorted {
    sort_range_by(self.items, self.levels[0], self.levels[1], (a, b) => a < b)
    self.is_level_zero_sorted = true
  }
  let num_items = self.get_num_retained()
  let quantiles = Array::make(num_items, 0L)
  let weights = Array::make(num_items, 0L)
  let my_levels = Array::make(src_num_levels + 1, 0)
  let offset = self.levels[0]
  for i = 0; i < num_items; i = i + 1 {
    quantiles[i] = self.items[offset + i]
  }
  let mut dst_level = 0
  let mut weight = 1L
  for src_level = 0; src_level < src_num_levels; src_level = src_level + 1 {
    let from_idx = self.levels[src_level] - offset
    let to_idx = self.levels[src_level + 1] - offset
    if from_idx < to_idx {
      for j = from_idx; j < to_idx; j = j + 1 {
        weights[j] = weight
      }
      my_levels[dst_level] = from_idx
      my_levels[dst_level + 1] = to_idx
      dst_level = dst_level + 1
    }
    weight = weight << 1
  }
  blocky_tandem_merge_sort_by(quantiles, weights, my_levels, dst_level, (a, b) => {
    a < b
  })
  let _ = convert_to_cumulative(weights)
  let (adj_q, adj_w) = include_min_max_by(
    quantiles,
    weights,
    self.max_item,
    self.min_item,
    (a, b) => a != b,
  )
  self.sv_quantiles = adj_q
  self.sv_cum_weights = adj_w
  self.sv_valid = true
}

///|
/// Returns the approximate median (50th percentile).
pub fn KllLongsSketch::get_median(
  self : KllLongsSketch,
  criteria~ : SearchCriteria = Inclusive,
) -> Int64 raise KllError {
  self.get_quantile(0.5, criteria~)
}

///|
/// Returns the approximate quantile for `percentile` in `[0.0, 100.0]` (e.g. `99.0` for p99).
pub fn KllLongsSketch::get_percentile(
  self : KllLongsSketch,
  percentile : Double,
  criteria~ : SearchCriteria = Inclusive,
) -> Int64 raise KllError {
  if percentile.is_nan() || percentile < 0.0 || percentile > 100.0 {
    raise KllError::InvalidRank(percentile / 100.0)
  }
  self.get_quantile(percentile / 100.0, criteria~)
}

///|
/// Returns the approximate quantile for normalized `rank` in `[0.0, 1.0]`.
pub fn KllLongsSketch::get_quantile(
  self : KllLongsSketch,
  rank : Double,
  criteria~ : SearchCriteria = Inclusive,
) -> Int64 raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  check_normalized_rank(rank)
  self.ensure_sorted_view()
  let natural_rank = get_natural_rank(rank, self.n, criteria)
  let idx = match criteria {
    Inclusive => search_cum_weights_ge(self.sv_cum_weights, natural_rank)
    Exclusive => search_cum_weights_gt(self.sv_cum_weights, natural_rank)
  }
  if idx == -1 {
    self.sv_quantiles[self.sv_quantiles.length() - 1]
  } else {
    self.sv_quantiles[idx]
  }
}

///|
/// Returns approximate quantiles for an array of normalized ranks in `[0.0, 1.0]`.
pub fn KllLongsSketch::get_quantiles(
  self : KllLongsSketch,
  ranks : Array[Double],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Int64] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let out = Array::make(ranks.length(), 0L)
  for i = 0; i < ranks.length(); i = i + 1 {
    check_normalized_rank(ranks[i])
    let natural_rank = get_natural_rank(ranks[i], self.n, criteria)
    let idx = match criteria {
      Inclusive => search_cum_weights_ge(self.sv_cum_weights, natural_rank)
      Exclusive => search_cum_weights_gt(self.sv_cum_weights, natural_rank)
    }
    out[i] = if idx == -1 {
      self.sv_quantiles[self.sv_quantiles.length() - 1]
    } else {
      self.sv_quantiles[idx]
    }
  }
  out
}

///|
/// Returns the approximate normalized rank of `value` in `[0.0, 1.0]`.
pub fn KllLongsSketch::get_rank(
  self : KllLongsSketch,
  value : Int64,
  criteria~ : SearchCriteria = Inclusive,
) -> Double raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let idx = match criteria {
    Inclusive => search_longs_le(self.sv_quantiles, value)
    Exclusive => search_longs_lt(self.sv_quantiles, value)
  }
  if idx == -1 {
    0.0
  } else {
    self.sv_cum_weights[idx].to_double() / self.n.to_double()
  }
}

///|
/// Returns approximate normalized ranks for an array of values.
pub fn KllLongsSketch::get_ranks(
  self : KllLongsSketch,
  values : Array[Int64],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let out = Array::make(values.length(), 0.0)
  for i = 0; i < values.length(); i = i + 1 {
    let idx = match criteria {
      Inclusive => search_longs_le(self.sv_quantiles, values[i])
      Exclusive => search_longs_lt(self.sv_quantiles, values[i])
    }
    out[i] = if idx == -1 {
      0.0
    } else {
      self.sv_cum_weights[idx].to_double() / self.n.to_double()
    }
  }
  out
}

///|
fn check_longs_split_points(split_points : Array[Int64]) -> Unit raise KllError {
  let len = split_points.length()
  for i = 0; i < len - 1; i = i + 1 {
    if !(split_points[i] < split_points[i + 1]) {
      raise KllError::InvalidSplitPoints(
        "Split points must be unique and strictly increasing",
      )
    }
  }
}

///|
/// Returns an approximation to the Cumulative Distribution Function (CDF) at `split_points`.
pub fn KllLongsSketch::get_cdf(
  self : KllLongsSketch,
  split_points : Array[Int64],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  check_longs_split_points(split_points)
  self.ensure_sorted_view()
  let m = split_points.length()
  let buckets = Array::make(m + 1, 0.0)
  for i = 0; i < m; i = i + 1 {
    let idx = match criteria {
      Inclusive => search_longs_le(self.sv_quantiles, split_points[i])
      Exclusive => search_longs_lt(self.sv_quantiles, split_points[i])
    }
    buckets[i] = if idx == -1 {
      0.0
    } else {
      self.sv_cum_weights[idx].to_double() / self.n.to_double()
    }
  }
  buckets[m] = 1.0
  buckets
}

///|
/// Returns an approximation to the Probability Mass Function (PMF) over intervals defined by `split_points`.
pub fn KllLongsSketch::get_pmf(
  self : KllLongsSketch,
  split_points : Array[Int64],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  let buckets = self.get_cdf(split_points, criteria~)
  let len = buckets.length()
  for i = len - 1; i >= 1; i = i - 1 {
    buckets[i] = buckets[i] - buckets[i - 1]
  }
  buckets
}

///|
/// Computes `num_partitions` approximately equal-weight range-partition boundaries.
pub fn KllLongsSketch::get_partition_boundaries(
  self : KllLongsSketch,
  num_partitions : Int32,
  criteria~ : SearchCriteria = Inclusive,
) -> PartitionBoundaries[Int64] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  let (norm_ranks, nat_ranks, num_delta_items) = build_partition_ranks(
    num_partitions,
    self.n,
  )
  let boundaries = self.get_quantiles(norm_ranks, criteria~)
  boundaries[0] = self.min_item
  boundaries[num_partitions] = self.max_item
  {
    boundaries,
    nat_ranks,
    norm_ranks,
    num_delta_items,
    min_item: self.min_item,
    max_item: self.max_item,
    num_partitions,
    criteria,
  }
}

///|
/// Returns all retained `(item, weight)` pairs across all sketch levels (empty array if sketch is empty).
pub fn KllLongsSketch::iter_weighted(
  self : KllLongsSketch,
) -> Array[(Int64, Int64)] {
  if self.is_empty() {
    return []
  }
  let out : Array[(Int64, Int64)] = []
  let num_levels = self.get_num_levels()
  let mut weight = 1L
  for lvl = 0; lvl < num_levels; lvl = lvl + 1 {
    let start = self.levels[lvl]
    let end = self.levels[lvl + 1]
    for i = start; i < end; i = i + 1 {
      out.push((self.items[i], weight))
    }
    weight = weight << 1
  }
  out
}

///|
/// Returns a copy of the sorted view `(quantiles, cumulative_weights)`.
pub fn KllLongsSketch::get_sorted_view(
  self : KllLongsSketch,
) -> (Array[Int64], Array[Int64]) raise KllError {
  self.ensure_sorted_view()
  (self.sv_quantiles.copy(), self.sv_cum_weights.copy())
}

///|
/// Returns a human-readable summary of this sketch.
pub fn KllLongsSketch::summary(
  self : KllLongsSketch,
  with_levels~ : Bool = false,
) -> String {
  let sb = StringBuilder()
  sb.write_string("### KllLongsSketch Summary:\n")
  sb.write_string("   K                     : \{self.k}\n")
  sb.write_string("   Dynamic min K         : \{self.min_k}\n")
  sb.write_string("   M                     : \{self.m}\n")
  sb.write_string("   N                     : \{self.n}\n")
  sb.write_string(
    "   Epsilon               : \{self.get_normalized_rank_error(false)}\n",
  )
  sb.write_string(
    "   Epsilon PMF           : \{self.get_normalized_rank_error(true)}\n",
  )
  sb.write_string("   Empty                 : \{self.is_empty()}\n")
  sb.write_string("   Estimation Mode       : \{self.is_estimation_mode()}\n")
  sb.write_string("   Levels                : \{self.get_num_levels()}\n")
  sb.write_string("   Level 0 Sorted        : \{self.is_level_zero_sorted}\n")
  sb.write_string("   Retained Items        : \{self.get_num_retained()}\n")
  sb.write_string(
    "   Compact Storage Bytes : \{self.get_serialized_size_bytes()}\n",
  )
  if self.is_empty() {
    sb.write_string("   Min Item              : None\n")
    sb.write_string("   Max Item              : None\n")
  } else {
    sb.write_string("   Min Item              : \{self.min_item}\n")
    sb.write_string("   Max Item              : \{self.max_item}\n")
  }
  sb.write_string("### End sketch summary\n")
  if with_levels {
    let num_levels = self.get_num_levels()
    sb.write_string("### KLL Levels Array:\n")
    for lvl = 0; lvl < num_levels; lvl = lvl + 1 {
      let cap = level_capacity(self.k, num_levels, lvl, self.m)
      let actual = current_level_size(lvl, num_levels, self.levels)
      sb.write_string(
        "   Level \{lvl}: offset=\{self.levels[lvl]}, nominal_cap=\{cap}, size=\{actual}\n",
      )
    }
    sb.write_string(
      "   Top: offset=\{self.levels[num_levels]}\n### End Levels Array\n",
    )
  }
  sb.to_string()
}

///|
pub impl Show for KllLongsSketch with fn output(self, logger) {
  logger.write_string(self.summary())
}
