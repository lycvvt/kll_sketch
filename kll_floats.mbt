///|
/// On-heap Apache DataSketches KLL Quantiles Sketch for 32-bit IEEE-754 `Float` values.
pub struct KllFloatsSketch {
  k : Int32
  m : Int32
  mut n : Int64
  mut min_k : Int32
  mut is_level_zero_sorted : Bool
  mut min_item : Float
  mut max_item : Float
  mut levels : Array[Int32]
  mut items : Array[Float]
  mut rng_state : UInt64
  mut sv_valid : Bool
  mut sv_quantiles : Array[Float]
  mut sv_cum_weights : Array[Int64]
}

///|
/// Creates a new empty `KllFloatsSketch` with accuracy parameter `k` (default `200`, valid range `[8, 65535]`).
pub fn KllFloatsSketch::new(
  k~ : Int32 = DEFAULT_K,
) -> KllFloatsSketch raise KllError {
  KllFloatsSketch::new_with_seed(k~, DEFAULT_RNG_SEED)
}

///|
/// Creates a new empty `KllFloatsSketch` with an explicit compaction PRNG `seed` for deterministic runs.
pub fn KllFloatsSketch::new_with_seed(
  k~ : Int32 = DEFAULT_K,
  seed : UInt64,
) -> KllFloatsSketch raise KllError {
  check_k(k)
  let nan = Float::from_double(@double.not_a_number)
  let rng_state = if seed == 0UL { DEFAULT_RNG_SEED } else { seed }
  {
    k,
    m: DEFAULT_M,
    n: 0L,
    min_k: k,
    is_level_zero_sorted: false,
    min_item: nan,
    max_item: nan,
    levels: [k, k],
    items: [],
    rng_state,
    sv_valid: false,
    sv_quantiles: [],
    sv_cum_weights: [],
  }
}

///|
/// Deserializes a `KllFloatsSketch` from its Apache DataSketches compact little-endian binary format.
/// Supports compact empty (`preInts=2, serVer=1`), compact single-item (`preInts=2, serVer=2`),
/// compact full (`preInts=5, serVer=1`), and historical C++ v1 single-item images.
pub fn KllFloatsSketch::from_bytes(
  bytes : Bytes,
) -> KllFloatsSketch raise KllError {
  let info = validate_compact_image(bytes, 4)
  let nan = Float::from_double(@double.not_a_number)
  match info.structure {
    CompactEmpty =>
      {
        k: info.k,
        m: info.m,
        n: 0L,
        min_k: info.min_k,
        is_level_zero_sorted: info.is_level_zero_sorted,
        min_item: nan,
        max_item: nan,
        levels: info.levels,
        items: [],
        rng_state: DEFAULT_RNG_SEED,
        sv_valid: false,
        sv_quantiles: [],
        sv_cum_weights: [],
      }
    CompactSingle => {
      let item = read_f32_le(bytes, info.data_offset)
      if item.is_nan() {
        raise KllError::CorruptImage("Single-item float sketch contains NaN")
      }
      let items = Array::make(info.k, (0.0 : Float))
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
      let min_item = read_f32_le(bytes, offset)
      offset = offset + 4
      let max_item = read_f32_le(bytes, offset)
      offset = offset + 4
      if min_item.is_nan() || max_item.is_nan() {
        raise KllError::CorruptImage(
          "Compact full float sketch has NaN min/max",
        )
      }
      if min_item > max_item {
        raise KllError::CorruptImage(
          "Compact full float sketch has minItem (\{min_item}) > maxItem (\{max_item})",
        )
      }
      if info.n == 1L && min_item != max_item {
        raise KllError::CorruptImage(
          "Compact full float sketch with n=1 must have minItem == maxItem",
        )
      }
      let capacity = info.levels[info.num_levels]
      let free_space = info.levels[0]
      let retained = capacity - free_space
      let items = Array::make(capacity, (0.0 : Float))
      for i = 0; i < retained; i = i + 1 {
        let v = read_f32_le(bytes, offset)
        if v.is_nan() {
          raise KllError::CorruptImage(
            "Compact full float sketch contains NaN item",
          )
        }
        if v < min_item || v > max_item {
          raise KllError::CorruptImage(
            "Compact full float sketch item (\{v}) outside [minItem, maxItem] ([\{min_item}, \{max_item}])",
          )
        }
        items[free_space + i] = v
        offset = offset + 4
      }
      let check_start_lvl = if info.is_level_zero_sorted { 0 } else { 1 }
      for lvl = check_start_lvl; lvl < info.num_levels; lvl = lvl + 1 {
        let beg = info.levels[lvl]
        let end = info.levels[lvl + 1]
        for i = beg + 1; i < end; i = i + 1 {
          if items[i] < items[i - 1] {
            raise KllError::CorruptImage(
              "Compact full float sketch level \{lvl} is not sorted",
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
pub fn KllFloatsSketch::to_bytes(self : KllFloatsSketch) -> Bytes {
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
    push_f32_le(buf, DATA_START_SINGLE_ITEM, self.items[self.levels[0]])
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
  push_f32_le(buf, offset, self.min_item)
  offset = offset + 4
  push_f32_le(buf, offset, self.max_item)
  offset = offset + 4

  let start = self.levels[0]
  let end = self.levels[num_levels]
  for i = start; i < end; i = i + 1 {
    push_f32_le(buf, offset, self.items[i])
    offset = offset + 4
  }
  Bytes::from_array(buf)
}

///|
fn KllFloatsSketch::ensure_capacity(self : KllFloatsSketch) -> Unit {
  if self.items.length() == 0 {
    self.items = Array::make(self.k, (0.0 : Float))
  }
}

///|
/// Updates the sketch with a single `Float` value. `NaN` values are silently ignored per specification.
pub fn KllFloatsSketch::update(self : KllFloatsSketch, item : Float) -> Unit {
  if item.is_nan() {
    return
  }
  if self.n == @int64.MAX_VALUE {
    return
  }
  self.ensure_capacity()
  self.update_internal(item)
  self.sv_valid = false
}

///|
/// Updates the sketch with all elements in `items`. `NaN` values are ignored.
pub fn KllFloatsSketch::update_all(
  self : KllFloatsSketch,
  items : Array[Float],
) -> Unit raise KllError {
  self.update_slice(items, 0, items.length())
}

///|
/// Updates the sketch with `length` elements from `items` starting at `offset`.
/// Uses a fast bulk-copy path when no `NaN` is present in the slice.
pub fn KllFloatsSketch::update_slice(
  self : KllFloatsSketch,
  items : Array[Float],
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
  let end = offset + length
  let mut has_nan = false
  for i = offset; i < end; i = i + 1 {
    if items[i].is_nan() {
      has_nan = true
      break
    }
  }
  if !has_nan {
    if self.n == 0L || self.min_item.is_nan() {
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
        self.min_item = float_min(self.min_item, v)
        self.max_item = float_max(self.max_item, v)
      }
      count = count + to_copy
      self.n = self.n + to_copy.to_int64()
      self.levels[0] = dst_offset
    }
    self.is_level_zero_sorted = false
    self.sv_valid = false
    return
  }
  for i = offset; i < end; i = i + 1 {
    let v = items[i]
    if !v.is_nan() {
      self.update_internal(v)
      self.sv_valid = false
    }
  }
}

///|
/// Updates the sketch with `item` repeated `weight` times (`weight >= 1`). `NaN` values are ignored.
pub fn KllFloatsSketch::update_weighted(
  self : KllFloatsSketch,
  item : Float,
  weight : Int64,
) -> Unit raise KllError {
  if item.is_nan() {
    return
  }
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
    let tmp : KllFloatsSketch = {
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
fn KllFloatsSketch::update_internal(
  self : KllFloatsSketch,
  item : Float,
) -> Unit {
  let mut free_space = self.levels[0]
  if free_space == 0 {
    self.compress_while_updating()
    free_space = self.levels[0]
  }
  if self.n == 0L || self.min_item.is_nan() {
    self.min_item = item
    self.max_item = item
  } else {
    self.min_item = float_min(self.min_item, item)
    self.max_item = float_max(self.max_item, item)
  }
  self.n = self.n + 1L
  self.is_level_zero_sorted = false
  let next_pos = free_space - 1
  self.levels[0] = next_pos
  self.items[next_pos] = item
}

///|
fn KllFloatsSketch::add_empty_top_level(self : KllFloatsSketch) -> Unit {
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

  let new_items = Array::make(new_total_cap, (0.0 : Float))
  for i = 0; i < cur_total_cap; i = i + 1 {
    new_items[delta_cap + i] = self.items[i]
  }

  self.levels = new_levels
  self.items = new_items
}

///|
fn KllFloatsSketch::compress_while_updating(self : KllFloatsSketch) -> Unit {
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
    sort_floats_range(self.items, adj_beg, adj_beg + adj_pop)
  }
  if pop_above == 0 {
    let (bit, next_state) = next_rng_bit(self.rng_state)
    self.rng_state = next_state
    randomly_halve_up_floats(self.items, adj_beg, adj_pop, bit)
  } else {
    let (bit, next_state) = next_rng_bit(self.rng_state)
    self.rng_state = next_state
    randomly_halve_down_floats(self.items, adj_beg, adj_pop, bit)
    merge_sorted_floats(
      self.items,
      adj_beg,
      half_adj_pop,
      self.items,
      raw_end,
      pop_above,
      self.items,
      adj_beg + half_adj_pop,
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
pub fn KllFloatsSketch::merge(
  self : KllFloatsSketch,
  other : KllFloatsSketch,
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
    let workbuf = Array::make(tmp_space, (0.0 : Float))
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

    populate_floats_work_arrays(
      workbuf, worklevels, provisional_num_levels, my_cur_num_levels, my_cur_levels,
      my_cur_items, other_num_levels, other_levels, other_items,
    )

    let (new_num_levels, target_item_count, cur_item_count, next_rng) = general_floats_compress(
      self.k,
      self.m,
      provisional_num_levels,
      workbuf,
      worklevels,
      workbuf,
      outlevels,
      self.is_level_zero_sorted,
      self.rng_state,
    )
    self.rng_state = next_rng

    let free_space_at_bottom = target_item_count - cur_item_count
    let shift = free_space_at_bottom - outlevels[0]

    my_new_levels = Array::make(new_num_levels + 1, 0)
    for lvl = 0; lvl <= new_num_levels; lvl = lvl + 1 {
      my_new_levels[lvl] = outlevels[lvl] + shift
    }

    my_new_items = Array::make(target_item_count, (0.0 : Float))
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

  if my_empty || my_min.is_nan() {
    self.min_item = other.min_item
    self.max_item = other.max_item
  } else {
    self.min_item = float_min(my_min, other.min_item)
    self.max_item = float_max(my_max, other.max_item)
  }
  self.sv_valid = false
}

///|
/// Merges all sketches in `others` into `self` in order without modifying any source sketch.
pub fn KllFloatsSketch::merge_all(
  self : KllFloatsSketch,
  others : Array[KllFloatsSketch],
) -> Unit raise KllError {
  for other in others {
    self.merge(other)
  }
}

///|
/// Returns a new sketch downsampled to accuracy parameter `new_k` (`8 <= new_k <= self.k`).
/// Leaves `self` unmodified.
pub fn KllFloatsSketch::down_sample(
  self : KllFloatsSketch,
  new_k : Int32,
) -> KllFloatsSketch raise KllError {
  check_k(new_k)
  if new_k > self.k {
    raise KllError::InvalidArgument(
      "new_k (\{new_k}) must be <= current k (\{self.k})",
    )
  }
  let target = KllFloatsSketch::new_with_seed(k=new_k, self.rng_state)
  target.merge(self)
  target
}

///|
/// Returns an upper bound on the compact serialized byte size of a `KllFloatsSketch` for given `k` and `n`.
pub fn KllFloatsSketch::max_serialized_size_bytes(
  k : Int32,
  n : Int64,
) -> Int32 raise KllError {
  max_compact_serialized_size_bytes(k, n, 4)
}

///|
/// Returns an independent deep copy of this sketch.
pub fn KllFloatsSketch::copy(self : KllFloatsSketch) -> KllFloatsSketch {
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
pub fn KllFloatsSketch::reset(self : KllFloatsSketch) -> Unit {
  let nan = Float::from_double(@double.not_a_number)
  self.n = 0L
  self.min_k = self.k
  self.is_level_zero_sorted = false
  self.min_item = nan
  self.max_item = nan
  self.levels = [self.k, self.k]
  self.items = []
  self.sv_valid = false
}

///|
pub fn KllFloatsSketch::get_k(self : KllFloatsSketch) -> Int32 {
  self.k
}

///|
pub fn KllFloatsSketch::get_min_k(self : KllFloatsSketch) -> Int32 {
  self.min_k
}

///|
pub fn KllFloatsSketch::get_m(self : KllFloatsSketch) -> Int32 {
  self.m
}

///|
pub fn KllFloatsSketch::get_n(self : KllFloatsSketch) -> Int64 {
  self.n
}

///|
pub fn KllFloatsSketch::get_num_levels(self : KllFloatsSketch) -> Int32 {
  self.levels.length() - 1
}

///|
pub fn KllFloatsSketch::get_num_retained(self : KllFloatsSketch) -> Int32 {
  self.levels[self.get_num_levels()] - self.levels[0]
}

///|
pub fn KllFloatsSketch::is_empty(self : KllFloatsSketch) -> Bool {
  self.n == 0L
}

///|
pub fn KllFloatsSketch::is_estimation_mode(self : KllFloatsSketch) -> Bool {
  self.get_num_levels() > 1
}

///|
pub fn KllFloatsSketch::is_level_zero_sorted(self : KllFloatsSketch) -> Bool {
  self.is_level_zero_sorted
}

///|
pub fn KllFloatsSketch::get_min_item(
  self : KllFloatsSketch,
) -> Float raise KllError {
  if self.is_empty() || self.min_item.is_nan() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.min_item
}

///|
pub fn KllFloatsSketch::get_max_item(
  self : KllFloatsSketch,
) -> Float raise KllError {
  if self.is_empty() || self.max_item.is_nan() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.max_item
}

///|
pub fn KllFloatsSketch::get_normalized_rank_error(
  self : KllFloatsSketch,
  pmf : Bool,
) -> Double {
  get_normalized_rank_error(self.min_k, pmf)
}

///|
pub fn KllFloatsSketch::get_rank_lower_bound(
  self : KllFloatsSketch,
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
pub fn KllFloatsSketch::get_rank_upper_bound(
  self : KllFloatsSketch,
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
pub fn KllFloatsSketch::get_quantile_lower_bound(
  self : KllFloatsSketch,
  rank : Double,
) -> Float raise KllError {
  check_normalized_rank(rank)
  self.get_quantile(self.get_rank_lower_bound(rank))
}

///|
pub fn KllFloatsSketch::get_quantile_upper_bound(
  self : KllFloatsSketch,
  rank : Double,
) -> Float raise KllError {
  check_normalized_rank(rank)
  self.get_quantile(self.get_rank_upper_bound(rank))
}

///|
pub fn KllFloatsSketch::get_serialized_size_bytes(
  self : KllFloatsSketch,
) -> Int32 {
  if self.n == 0L {
    DATA_START_SINGLE_ITEM
  } else if self.n == 1L {
    DATA_START_SINGLE_ITEM + 4
  } else {
    DATA_START_FULL +
    self.get_num_levels() * 4 +
    8 +
    self.get_num_retained() * 4
  }
}

///|
fn KllFloatsSketch::ensure_sorted_view(
  self : KllFloatsSketch,
) -> Unit raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  if self.sv_valid {
    return
  }
  let src_num_levels = self.get_num_levels()
  if !self.is_level_zero_sorted {
    sort_floats_range(self.items, self.levels[0], self.levels[1])
    self.is_level_zero_sorted = true
  }
  let num_items = self.get_num_retained()
  let quantiles = Array::make(num_items, (0.0 : Float))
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
  blocky_tandem_merge_sort_floats(quantiles, weights, my_levels, dst_level)
  let _ = convert_to_cumulative(weights)
  let (adj_q, adj_w) = include_floats_min_max(
    quantiles,
    weights,
    self.max_item,
    self.min_item,
  )
  self.sv_quantiles = adj_q
  self.sv_cum_weights = adj_w
  self.sv_valid = true
}

///|
/// Returns the approximate median (50th percentile).
pub fn KllFloatsSketch::get_median(
  self : KllFloatsSketch,
  criteria~ : SearchCriteria = Inclusive,
) -> Float raise KllError {
  self.get_quantile(0.5, criteria~)
}

///|
/// Returns the approximate quantile for `percentile` in `[0.0, 100.0]` (e.g. `99.0` for p99).
pub fn KllFloatsSketch::get_percentile(
  self : KllFloatsSketch,
  percentile : Double,
  criteria~ : SearchCriteria = Inclusive,
) -> Float raise KllError {
  if percentile.is_nan() || percentile < 0.0 || percentile > 100.0 {
    raise KllError::InvalidRank(percentile / 100.0)
  }
  self.get_quantile(percentile / 100.0, criteria~)
}

///|
/// Returns the approximate quantile for normalized `rank` in `[0.0, 1.0]`.
pub fn KllFloatsSketch::get_quantile(
  self : KllFloatsSketch,
  rank : Double,
  criteria~ : SearchCriteria = Inclusive,
) -> Float raise KllError {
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
pub fn KllFloatsSketch::get_quantiles(
  self : KllFloatsSketch,
  ranks : Array[Double],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Float] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let out = Array::make(ranks.length(), (0.0 : Float))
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
pub fn KllFloatsSketch::get_rank(
  self : KllFloatsSketch,
  value : Float,
  criteria~ : SearchCriteria = Inclusive,
) -> Double raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  if value.is_nan() {
    raise KllError::InvalidArgument("Query value must not be NaN")
  }
  self.ensure_sorted_view()
  let idx = match criteria {
    Inclusive => search_floats_le(self.sv_quantiles, value)
    Exclusive => search_floats_lt(self.sv_quantiles, value)
  }
  if idx == -1 {
    0.0
  } else {
    self.sv_cum_weights[idx].to_double() / self.n.to_double()
  }
}

///|
/// Returns approximate normalized ranks for an array of values.
pub fn KllFloatsSketch::get_ranks(
  self : KllFloatsSketch,
  values : Array[Float],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let out = Array::make(values.length(), 0.0)
  for i = 0; i < values.length(); i = i + 1 {
    let v = values[i]
    if v.is_nan() {
      raise KllError::InvalidArgument("Query value must not be NaN")
    }
    let idx = match criteria {
      Inclusive => search_floats_le(self.sv_quantiles, v)
      Exclusive => search_floats_lt(self.sv_quantiles, v)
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
fn check_floats_split_points(
  split_points : Array[Float],
) -> Unit raise KllError {
  let len = split_points.length()
  if len == 1 && split_points[0].is_nan() {
    raise KllError::InvalidSplitPoints(
      "Split points must be unique, strictly increasing, and not NaN",
    )
  }
  for i = 0; i < len - 1; i = i + 1 {
    if !(split_points[i] < split_points[i + 1]) {
      raise KllError::InvalidSplitPoints(
        "Split points must be unique, strictly increasing, and not NaN",
      )
    }
  }
}

///|
/// Returns an approximation to the Cumulative Distribution Function (CDF) at `split_points`.
pub fn KllFloatsSketch::get_cdf(
  self : KllFloatsSketch,
  split_points : Array[Float],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  check_floats_split_points(split_points)
  self.ensure_sorted_view()
  let m = split_points.length()
  let buckets = Array::make(m + 1, 0.0)
  for i = 0; i < m; i = i + 1 {
    let idx = match criteria {
      Inclusive => search_floats_le(self.sv_quantiles, split_points[i])
      Exclusive => search_floats_lt(self.sv_quantiles, split_points[i])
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
pub fn KllFloatsSketch::get_pmf(
  self : KllFloatsSketch,
  split_points : Array[Float],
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
pub fn KllFloatsSketch::get_partition_boundaries(
  self : KllFloatsSketch,
  num_partitions : Int32,
  criteria~ : SearchCriteria = Inclusive,
) -> PartitionBoundaries[Float] raise KllError {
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
pub fn KllFloatsSketch::iter_weighted(
  self : KllFloatsSketch,
) -> Array[(Float, Int64)] {
  if self.is_empty() {
    return []
  }
  let out : Array[(Float, Int64)] = []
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
pub fn KllFloatsSketch::get_sorted_view(
  self : KllFloatsSketch,
) -> (Array[Float], Array[Int64]) raise KllError {
  self.ensure_sorted_view()
  (self.sv_quantiles.copy(), self.sv_cum_weights.copy())
}

///|
/// Returns a human-readable summary of this sketch.
pub fn KllFloatsSketch::summary(
  self : KllFloatsSketch,
  with_levels~ : Bool = false,
) -> String {
  let sb = StringBuilder()
  sb.write_string("### KllFloatsSketch Summary:\n")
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
    sb.write_string("   Min Item              : NaN\n")
    sb.write_string("   Max Item              : NaN\n")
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
pub impl Show for KllFloatsSketch with fn output(self, logger) {
  logger.write_string(self.summary())
}

// --- Floats internal helpers ---

///|
fn sort_floats_range(arr : Array[Float], start : Int32, end : Int32) -> Unit {
  let n = end - start
  if n <= 1 {
    return
  }
  if n <= 24 {
    for i = start + 1; i < end; i = i + 1 {
      let key = arr[i]
      let mut j = i - 1
      while j >= start && float_less_for_sort(key, arr[j]) {
        arr[j + 1] = arr[j]
        j = j - 1
      }
      arr[j + 1] = key
    }
    return
  }
  let mut root = n / 2 - 1
  while root >= 0 {
    sift_down_floats(arr, start, root, n)
    root = root - 1
  }
  let mut heap_size = n - 1
  while heap_size > 0 {
    let tmp = arr[start]
    arr[start] = arr[start + heap_size]
    arr[start + heap_size] = tmp
    sift_down_floats(arr, start, 0, heap_size)
    heap_size = heap_size - 1
  }
}

///|
fn sift_down_floats(
  arr : Array[Float],
  base : Int32,
  start_root : Int32,
  count : Int32,
) -> Unit {
  let mut root = start_root
  while root * 2 + 1 < count {
    let left = root * 2 + 1
    let mut swap_idx = root
    if float_less_for_sort(arr[base + swap_idx], arr[base + left]) {
      swap_idx = left
    }
    if left + 1 < count &&
      float_less_for_sort(arr[base + swap_idx], arr[base + left + 1]) {
      swap_idx = left + 1
    }
    if swap_idx == root {
      return
    }
    let tmp = arr[base + root]
    arr[base + root] = arr[base + swap_idx]
    arr[base + swap_idx] = tmp
    root = swap_idx
  }
}

///|
fn randomly_halve_down_floats(
  buf : Array[Float],
  start : Int32,
  length : Int32,
  offset : Int32,
) -> Unit {
  let half = length / 2
  let mut j = start + offset
  for i = start; i < start + half; i = i + 1 {
    buf[i] = buf[j]
    j = j + 2
  }
}

///|
fn randomly_halve_up_floats(
  buf : Array[Float],
  start : Int32,
  length : Int32,
  offset : Int32,
) -> Unit {
  let half = length / 2
  let mut j = start + length - 1 - offset
  for i = start + length - 1; i >= start + half; i = i - 1 {
    buf[i] = buf[j]
    j = j - 2
  }
}

///|
fn merge_sorted_floats(
  buf_a : Array[Float],
  start_a : Int32,
  len_a : Int32,
  buf_b : Array[Float],
  start_b : Int32,
  len_b : Int32,
  buf_c : Array[Float],
  start_c : Int32,
) -> Unit {
  let lim_a = start_a + len_a
  let lim_b = start_b + len_b
  let lim_c = start_c + len_a + len_b
  let mut a = start_a
  let mut b = start_b
  for c = start_c; c < lim_c; c = c + 1 {
    if a == lim_a {
      buf_c[c] = buf_b[b]
      b = b + 1
    } else if b == lim_b || buf_a[a] < buf_b[b] {
      buf_c[c] = buf_a[a]
      a = a + 1
    } else {
      buf_c[c] = buf_b[b]
      b = b + 1
    }
  }
}

///|
fn populate_floats_work_arrays(
  workbuf : Array[Float],
  worklevels : Array[Int32],
  provisional_num_levels : Int32,
  my_num_levels : Int32,
  my_levels : Array[Int32],
  my_items : Array[Float],
  other_num_levels : Int32,
  other_levels : Array[Int32],
  other_items : Array[Float],
) -> Unit {
  worklevels[0] = 0
  let self_pop_zero = current_level_size(0, my_num_levels, my_levels)
  let self_start0 = my_levels[0]
  for i = 0; i < self_pop_zero; i = i + 1 {
    workbuf[i] = my_items[self_start0 + i]
  }
  worklevels[1] = self_pop_zero

  for lvl = 1; lvl < provisional_num_levels; lvl = lvl + 1 {
    let self_pop = current_level_size(lvl, my_num_levels, my_levels)
    let other_pop = current_level_size(lvl, other_num_levels, other_levels)
    let dst_start = worklevels[lvl]
    worklevels[lvl + 1] = dst_start + self_pop + other_pop
    if self_pop == 0 && other_pop == 0 {
      continue
    }
    if self_pop > 0 && other_pop == 0 {
      let s = my_levels[lvl]
      for i = 0; i < self_pop; i = i + 1 {
        workbuf[dst_start + i] = my_items[s + i]
      }
    } else if self_pop == 0 && other_pop > 0 {
      let s = other_levels[lvl]
      for i = 0; i < other_pop; i = i + 1 {
        workbuf[dst_start + i] = other_items[s + i]
      }
    } else {
      merge_sorted_floats(
        my_items,
        my_levels[lvl],
        self_pop,
        other_items,
        other_levels[lvl],
        other_pop,
        workbuf,
        dst_start,
      )
    }
  }
}

///|
fn general_floats_compress(
  k : Int32,
  m : Int32,
  num_levels_in : Int32,
  in_buf : Array[Float],
  in_levels : Array[Int32],
  out_buf : Array[Float],
  out_levels : Array[Int32],
  is_level_zero_sorted : Bool,
  rng_state_in : UInt64,
) -> (Int32, Int32, Int32, UInt64) {
  let mut rng_state = rng_state_in
  let mut num_levels = num_levels_in
  let mut current_item_count = in_levels[num_levels] - in_levels[0]
  let mut target_item_count = compute_total_item_capacity(k, m, num_levels)
  let mut done = false
  out_levels[0] = 0
  let mut cur_level = -1
  while !done {
    cur_level = cur_level + 1
    if cur_level == num_levels - 1 {
      in_levels[cur_level + 2] = in_levels[cur_level + 1]
    }
    let raw_beg = in_levels[cur_level]
    let raw_lim = in_levels[cur_level + 1]
    let raw_pop = raw_lim - raw_beg

    if current_item_count < target_item_count ||
      raw_pop < level_capacity(k, num_levels, cur_level, m) {
      let dst_beg = out_levels[cur_level]
      for i = 0; i < raw_pop; i = i + 1 {
        out_buf[dst_beg + i] = in_buf[raw_beg + i]
      }
      out_levels[cur_level + 1] = dst_beg + raw_pop
    } else {
      let pop_above = in_levels[cur_level + 2] - raw_lim
      let odd_pop = (raw_pop & 1) == 1
      let adj_beg = if odd_pop { raw_beg + 1 } else { raw_beg }
      let adj_pop = if odd_pop { raw_pop - 1 } else { raw_pop }
      let half_adj_pop = adj_pop / 2

      if odd_pop {
        out_buf[out_levels[cur_level]] = in_buf[raw_beg]
        out_levels[cur_level + 1] = out_levels[cur_level] + 1
      } else {
        out_levels[cur_level + 1] = out_levels[cur_level]
      }

      if cur_level == 0 && !is_level_zero_sorted {
        sort_floats_range(in_buf, adj_beg, adj_beg + adj_pop)
      }

      if pop_above == 0 {
        let (bit, next_s) = next_rng_bit(rng_state)
        rng_state = next_s
        randomly_halve_up_floats(in_buf, adj_beg, adj_pop, bit)
      } else {
        let (bit, next_s) = next_rng_bit(rng_state)
        rng_state = next_s
        randomly_halve_down_floats(in_buf, adj_beg, adj_pop, bit)
        merge_sorted_floats(
          in_buf,
          adj_beg,
          half_adj_pop,
          in_buf,
          raw_lim,
          pop_above,
          in_buf,
          adj_beg + half_adj_pop,
        )
      }

      current_item_count = current_item_count - half_adj_pop
      in_levels[cur_level + 1] = in_levels[cur_level + 1] - half_adj_pop

      if cur_level == num_levels - 1 {
        num_levels = num_levels + 1
        target_item_count = target_item_count +
          level_capacity(k, num_levels, 0, m)
      }
    }

    if cur_level == num_levels - 1 {
      done = true
    }
  }
  (num_levels, target_item_count, current_item_count, rng_state)
}

///|
fn blocky_tandem_merge_sort_floats(
  quantiles : Array[Float],
  weights : Array[Int64],
  levels : Array[Int32],
  num_levels : Int32,
) -> Unit {
  if num_levels <= 1 {
    return
  }
  let quantiles_tmp = quantiles.copy()
  let weights_tmp = weights.copy()
  blocky_tandem_merge_sort_floats_rec(
    quantiles_tmp, weights_tmp, quantiles, weights, levels, 0, num_levels,
  )
}

///|
fn blocky_tandem_merge_sort_floats_rec(
  q_src : Array[Float],
  w_src : Array[Int64],
  q_dst : Array[Float],
  w_dst : Array[Int64],
  levels : Array[Int32],
  starting_level : Int32,
  num_levels : Int32,
) -> Unit {
  if num_levels == 1 {
    return
  }
  let num_levels1 = num_levels / 2
  let num_levels2 = num_levels - num_levels1
  let starting_level1 = starting_level
  let starting_level2 = starting_level + num_levels1
  blocky_tandem_merge_sort_floats_rec(
    q_dst, w_dst, q_src, w_src, levels, starting_level1, num_levels1,
  )
  blocky_tandem_merge_sort_floats_rec(
    q_dst, w_dst, q_src, w_src, levels, starting_level2, num_levels2,
  )
  tandem_merge_floats(
    q_src, w_src, q_dst, w_dst, levels, starting_level1, num_levels1, starting_level2,
    num_levels2,
  )
}

///|
fn tandem_merge_floats(
  q_src : Array[Float],
  w_src : Array[Int64],
  q_dst : Array[Float],
  w_dst : Array[Int64],
  level_starts : Array[Int32],
  starting_level1 : Int32,
  num_levels1 : Int32,
  starting_level2 : Int32,
  num_levels2 : Int32,
) -> Unit {
  let from1 = level_starts[starting_level1]
  let to1 = level_starts[starting_level1 + num_levels1]
  let from2 = level_starts[starting_level2]
  let to2 = level_starts[starting_level2 + num_levels2]
  let mut i1 = from1
  let mut i2 = from2
  let mut dst = from1
  while i1 < to1 && i2 < to2 {
    if q_src[i1] < q_src[i2] {
      q_dst[dst] = q_src[i1]
      w_dst[dst] = w_src[i1]
      i1 = i1 + 1
    } else {
      q_dst[dst] = q_src[i2]
      w_dst[dst] = w_src[i2]
      i2 = i2 + 1
    }
    dst = dst + 1
  }
  while i1 < to1 {
    q_dst[dst] = q_src[i1]
    w_dst[dst] = w_src[i1]
    i1 = i1 + 1
    dst = dst + 1
  }
  while i2 < to2 {
    q_dst[dst] = q_src[i2]
    w_dst[dst] = w_src[i2]
    i2 = i2 + 1
    dst = dst + 1
  }
}

///|
fn include_floats_min_max(
  quantiles_in : Array[Float],
  cum_weights_in : Array[Int64],
  max_item : Float,
  min_item : Float,
) -> (Array[Float], Array[Int64]) {
  let len_in = cum_weights_in.length()
  let adj_low = quantiles_in[0] != min_item
  let adj_high = quantiles_in[len_in - 1] != max_item
  if !adj_low && !adj_high {
    return (quantiles_in, cum_weights_in)
  }
  let adj_len = len_in +
    (if adj_low { 1 } else { 0 }) +
    (if adj_high { 1 } else { 0 })
  let adj_q = Array::make(adj_len, (0.0 : Float))
  let adj_w = Array::make(adj_len, 0L)
  let offset = if adj_low { 1 } else { 0 }
  for i = 0; i < len_in; i = i + 1 {
    adj_q[offset + i] = quantiles_in[i]
    adj_w[offset + i] = cum_weights_in[i]
  }
  if adj_low {
    adj_q[0] = min_item
    adj_w[0] = 1L
  }
  if adj_high {
    adj_q[adj_len - 1] = max_item
    adj_w[adj_len - 1] = cum_weights_in[len_in - 1]
    adj_w[adj_len - 2] = cum_weights_in[len_in - 1] - 1L
  }
  (adj_q, adj_w)
}
