///|
/// Generic on-heap Apache DataSketches KLL Quantiles Sketch for any ordered type `T : Compare`.
///
/// Works seamlessly with `String`, timestamps, tuples, and custom user-defined structs
/// implementing `Compare`, without requiring a `Default` value.
pub struct KllItemsSketch[T] {
  k : Int32
  m : Int32
  mut n : Int64
  mut min_k : Int32
  mut is_level_zero_sorted : Bool
  mut min_item : T?
  mut max_item : T?
  mut levels : Array[Int32]
  mut items : Array[T]
  mut rng_state : UInt64
  mut sv_valid : Bool
  mut sv_quantiles : Array[T]
  mut sv_cum_weights : Array[Int64]
}

///|
/// Creates a new empty `KllItemsSketch[T]` with accuracy parameter `k` (default `200`, valid range `[8, 65535]`).
pub fn[T] KllItemsSketch::new(
  k~ : Int32 = DEFAULT_K,
) -> KllItemsSketch[T] raise KllError {
  KllItemsSketch::new_with_seed(k~, DEFAULT_RNG_SEED)
}

///|
/// Creates a new empty `KllItemsSketch[T]` with an explicit compaction PRNG `seed`.
pub fn[T] KllItemsSketch::new_with_seed(
  k~ : Int32 = DEFAULT_K,
  seed : UInt64,
) -> KllItemsSketch[T] raise KllError {
  check_k(k)
  let rng_state = if seed == 0UL { DEFAULT_RNG_SEED } else { seed }
  {
    k,
    m: DEFAULT_M,
    n: 0L,
    min_k: k,
    is_level_zero_sorted: false,
    min_item: None,
    max_item: None,
    levels: [k, k],
    items: [],
    rng_state,
    sv_valid: false,
    sv_quantiles: [],
    sv_cum_weights: [],
  }
}

///|
fn[T] KllItemsSketch::ensure_capacity_with(
  self : KllItemsSketch[T],
  fill : T,
) -> Unit {
  if self.items.length() == 0 {
    self.items = Array::make(self.k, fill)
  }
}

///|
/// Updates the sketch with a single item.
pub fn[T : Compare] KllItemsSketch::update(
  self : KllItemsSketch[T],
  item : T,
) -> Unit {
  if self.n == @int64.MAX_VALUE {
    return
  }
  self.ensure_capacity_with(item)
  self.update_internal(item)
  self.sv_valid = false
}

///|
/// Updates the sketch with all items in `items`.
pub fn[T : Compare] KllItemsSketch::update_all(
  self : KllItemsSketch[T],
  items : Array[T],
) -> Unit raise KllError {
  self.update_slice(items, 0, items.length())
}

///|
/// Updates the sketch with `length` items from `items` starting at `offset`.
pub fn[T : Compare] KllItemsSketch::update_slice(
  self : KllItemsSketch[T],
  items : Array[T],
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
  self.ensure_capacity_with(items[offset])
  let end = offset + length
  for i = offset; i < end; i = i + 1 {
    self.update_internal(items[i])
  }
  self.sv_valid = false
}

///|
/// Updates the sketch with `item` repeated `weight` times (`weight >= 1`).
pub fn[T : Compare] KllItemsSketch::update_weighted(
  self : KllItemsSketch[T],
  item : T,
  weight : Int64,
) -> Unit raise KllError {
  if weight < 1L {
    raise KllError::InvalidArgument("Weight must be >= 1, got \{weight}")
  }
  check_n_increase(self.n, weight)
  self.ensure_capacity_with(item)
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
    let tmp : KllItemsSketch[T] = {
      k: self.k,
      m: self.m,
      n: weight,
      min_k: self.k,
      is_level_zero_sorted: false,
      min_item: Some(item),
      max_item: Some(item),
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
fn[T : Compare] KllItemsSketch::update_internal(
  self : KllItemsSketch[T],
  item : T,
) -> Unit {
  let mut free_space = self.levels[0]
  if free_space == 0 {
    self.compress_while_updating(item)
    free_space = self.levels[0]
  }
  match (self.min_item, self.max_item) {
    (Some(cur_min), Some(cur_max)) => {
      if item < cur_min {
        self.min_item = Some(item)
      }
      if item > cur_max {
        self.max_item = Some(item)
      }
    }
    _ => {
      self.min_item = Some(item)
      self.max_item = Some(item)
    }
  }
  self.n = self.n + 1L
  self.is_level_zero_sorted = false
  let next_pos = free_space - 1
  self.levels[0] = next_pos
  self.items[next_pos] = item
}

///|
fn[T] KllItemsSketch::add_empty_top_level(
  self : KllItemsSketch[T],
  fill : T,
) -> Unit {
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

  let new_items = Array::make(new_total_cap, fill)
  for i = 0; i < cur_total_cap; i = i + 1 {
    new_items[delta_cap + i] = self.items[i]
  }

  self.levels = new_levels
  self.items = new_items
}

///|
fn[T : Compare] KllItemsSketch::compress_while_updating(
  self : KllItemsSketch[T],
  fill : T,
) -> Unit {
  let level = find_level_to_compact(
    self.k,
    self.m,
    self.get_num_levels(),
    self.levels,
  )
  if level == self.get_num_levels() - 1 {
    self.add_empty_top_level(fill)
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
/// Raises `KllError::SelfMerge` if `self` and `other` are the same instance.
pub fn[T : Compare] KllItemsSketch::merge(
  self : KllItemsSketch[T],
  other : KllItemsSketch[T],
) -> Unit raise KllError {
  if physical_equal(self, other) {
    raise KllError::SelfMerge
  }
  if other.is_empty() {
    return
  }
  check_n_increase(self.n, other.n)

  let other_min = match other.min_item {
    Some(v) => v
    None => return
  }
  let other_max = match other.max_item {
    Some(v) => v
    None => return
  }

  let my_empty = self.is_empty()
  let my_min = self.min_item
  let my_max = self.max_item
  let my_min_k = self.min_k
  let final_n = self.n + other.n

  self.ensure_capacity_with(other_min)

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
    let workbuf = Array::make(tmp_space, other_min)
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

    my_new_items = Array::make(target_item_count, other_min)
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
    self.min_item = Some(other_min)
    self.max_item = Some(other_max)
  } else {
    match (my_min, my_max) {
      (Some(mn), Some(mx)) => {
        self.min_item = Some(if mn < other_min { mn } else { other_min })
        self.max_item = Some(if mx > other_max { mx } else { other_max })
      }
      _ => {
        self.min_item = Some(other_min)
        self.max_item = Some(other_max)
      }
    }
  }
  self.sv_valid = false
}

///|
/// Merges all sketches in `others` into `self` without modifying any source sketch.
pub fn[T : Compare] KllItemsSketch::merge_all(
  self : KllItemsSketch[T],
  others : Array[KllItemsSketch[T]],
) -> Unit raise KllError {
  for other in others {
    self.merge(other)
  }
}

///|
/// Returns a new sketch downsampled to `new_k` (`8 <= new_k <= self.k`).
pub fn[T : Compare] KllItemsSketch::down_sample(
  self : KllItemsSketch[T],
  new_k : Int32,
) -> KllItemsSketch[T] raise KllError {
  check_k(new_k)
  if new_k > self.k {
    raise KllError::InvalidArgument(
      "new_k (\{new_k}) must be <= current k (\{self.k})",
    )
  }
  let target : KllItemsSketch[T] = KllItemsSketch::new_with_seed(
    k=new_k,
    self.rng_state,
  )
  target.merge(self)
  target
}

///|
/// Returns an independent deep copy of this sketch.
pub fn[T] KllItemsSketch::copy(self : KllItemsSketch[T]) -> KllItemsSketch[T] {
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
pub fn[T] KllItemsSketch::reset(self : KllItemsSketch[T]) -> Unit {
  self.n = 0L
  self.min_k = self.k
  self.is_level_zero_sorted = false
  self.min_item = None
  self.max_item = None
  self.levels = [self.k, self.k]
  self.items = []
  self.sv_valid = false
  self.sv_quantiles = []
  self.sv_cum_weights = []
}

///|
pub fn[T] KllItemsSketch::get_k(self : KllItemsSketch[T]) -> Int32 {
  self.k
}

///|
pub fn[T] KllItemsSketch::get_min_k(self : KllItemsSketch[T]) -> Int32 {
  self.min_k
}

///|
pub fn[T] KllItemsSketch::get_m(self : KllItemsSketch[T]) -> Int32 {
  self.m
}

///|
pub fn[T] KllItemsSketch::get_n(self : KllItemsSketch[T]) -> Int64 {
  self.n
}

///|
pub fn[T] KllItemsSketch::get_num_levels(self : KllItemsSketch[T]) -> Int32 {
  self.levels.length() - 1
}

///|
pub fn[T] KllItemsSketch::get_num_retained(self : KllItemsSketch[T]) -> Int32 {
  self.levels[self.get_num_levels()] - self.levels[0]
}

///|
pub fn[T] KllItemsSketch::is_empty(self : KllItemsSketch[T]) -> Bool {
  self.n == 0L
}

///|
pub fn[T] KllItemsSketch::is_estimation_mode(self : KllItemsSketch[T]) -> Bool {
  self.get_num_levels() > 1
}

///|
pub fn[T] KllItemsSketch::is_level_zero_sorted(
  self : KllItemsSketch[T],
) -> Bool {
  self.is_level_zero_sorted
}

///|
pub fn[T] KllItemsSketch::get_min_item(
  self : KllItemsSketch[T],
) -> T raise KllError {
  match self.min_item {
    Some(v) => v
    None => raise KllError::EmptySketch("Sketch is empty")
  }
}

///|
pub fn[T] KllItemsSketch::get_max_item(
  self : KllItemsSketch[T],
) -> T raise KllError {
  match self.max_item {
    Some(v) => v
    None => raise KllError::EmptySketch("Sketch is empty")
  }
}

///|
pub fn[T] KllItemsSketch::get_normalized_rank_error(
  self : KllItemsSketch[T],
  pmf : Bool,
) -> Double {
  get_normalized_rank_error(self.min_k, pmf)
}

///|
pub fn[T] KllItemsSketch::get_rank_lower_bound(
  self : KllItemsSketch[T],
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
pub fn[T] KllItemsSketch::get_rank_upper_bound(
  self : KllItemsSketch[T],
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
pub fn[T : Compare] KllItemsSketch::get_quantile_lower_bound(
  self : KllItemsSketch[T],
  rank : Double,
) -> T raise KllError {
  check_normalized_rank(rank)
  self.get_quantile(self.get_rank_lower_bound(rank))
}

///|
pub fn[T : Compare] KllItemsSketch::get_quantile_upper_bound(
  self : KllItemsSketch[T],
  rank : Double,
) -> T raise KllError {
  check_normalized_rank(rank)
  self.get_quantile(self.get_rank_upper_bound(rank))
}

///|
fn[T : Compare] KllItemsSketch::ensure_sorted_view(
  self : KllItemsSketch[T],
) -> Unit raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  if self.sv_valid {
    return
  }
  let min_v = self.get_min_item()
  let max_v = self.get_max_item()
  let src_num_levels = self.get_num_levels()
  if !self.is_level_zero_sorted {
    sort_range_by(self.items, self.levels[0], self.levels[1], (a, b) => a < b)
    self.is_level_zero_sorted = true
  }
  let num_items = self.get_num_retained()
  let quantiles = Array::make(num_items, min_v)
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
  let (adj_q, adj_w) = include_min_max_by(quantiles, weights, max_v, min_v, (
    a,
    b,
  ) => a.compare(b) != 0)
  self.sv_quantiles = adj_q
  self.sv_cum_weights = adj_w
  self.sv_valid = true
}

///|
pub fn[T : Compare] KllItemsSketch::get_median(
  self : KllItemsSketch[T],
  criteria~ : SearchCriteria = Inclusive,
) -> T raise KllError {
  self.get_quantile(0.5, criteria~)
}

///|
pub fn[T : Compare] KllItemsSketch::get_percentile(
  self : KllItemsSketch[T],
  percentile : Double,
  criteria~ : SearchCriteria = Inclusive,
) -> T raise KllError {
  if percentile.is_nan() || percentile < 0.0 || percentile > 100.0 {
    raise KllError::InvalidRank(percentile / 100.0)
  }
  self.get_quantile(percentile / 100.0, criteria~)
}

///|
pub fn[T : Compare] KllItemsSketch::get_quantile(
  self : KllItemsSketch[T],
  rank : Double,
  criteria~ : SearchCriteria = Inclusive,
) -> T raise KllError {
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
pub fn[T : Compare] KllItemsSketch::get_quantiles(
  self : KllItemsSketch[T],
  ranks : Array[Double],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[T] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  if ranks.length() == 0 {
    return []
  }
  let out = Array::make(ranks.length(), self.sv_quantiles[0])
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
pub fn[T : Compare] KllItemsSketch::get_rank(
  self : KllItemsSketch[T],
  value : T,
  criteria~ : SearchCriteria = Inclusive,
) -> Double raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let idx = match criteria {
    Inclusive => search_le_by(self.sv_quantiles, value, (a, b) => a < b)
    Exclusive => search_lt_by(self.sv_quantiles, value, (a, b) => a < b)
  }
  if idx == -1 {
    0.0
  } else {
    self.sv_cum_weights[idx].to_double() / self.n.to_double()
  }
}

///|
pub fn[T : Compare] KllItemsSketch::get_ranks(
  self : KllItemsSketch[T],
  values : Array[T],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  self.ensure_sorted_view()
  let out = Array::make(values.length(), 0.0)
  for i = 0; i < values.length(); i = i + 1 {
    let idx = match criteria {
      Inclusive => search_le_by(self.sv_quantiles, values[i], (a, b) => a < b)
      Exclusive => search_lt_by(self.sv_quantiles, values[i], (a, b) => a < b)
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
fn[T : Compare] check_items_split_points(
  split_points : Array[T],
) -> Unit raise KllError {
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
pub fn[T : Compare] KllItemsSketch::get_cdf(
  self : KllItemsSketch[T],
  split_points : Array[T],
  criteria~ : SearchCriteria = Inclusive,
) -> Array[Double] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  check_items_split_points(split_points)
  self.ensure_sorted_view()
  let m = split_points.length()
  let buckets = Array::make(m + 1, 0.0)
  for i = 0; i < m; i = i + 1 {
    let idx = match criteria {
      Inclusive =>
        search_le_by(self.sv_quantiles, split_points[i], (a, b) => a < b)
      Exclusive =>
        search_lt_by(self.sv_quantiles, split_points[i], (a, b) => a < b)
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
pub fn[T : Compare] KllItemsSketch::get_pmf(
  self : KllItemsSketch[T],
  split_points : Array[T],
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
pub fn[T : Compare] KllItemsSketch::get_partition_boundaries(
  self : KllItemsSketch[T],
  num_partitions : Int32,
  criteria~ : SearchCriteria = Inclusive,
) -> PartitionBoundaries[T] raise KllError {
  if self.is_empty() {
    raise KllError::EmptySketch("Sketch is empty")
  }
  let min_v = self.get_min_item()
  let max_v = self.get_max_item()
  let (norm_ranks, nat_ranks, num_delta_items) = build_partition_ranks(
    num_partitions,
    self.n,
  )
  let boundaries = self.get_quantiles(norm_ranks, criteria~)
  boundaries[0] = min_v
  boundaries[num_partitions] = max_v
  {
    boundaries,
    nat_ranks,
    norm_ranks,
    num_delta_items,
    min_item: min_v,
    max_item: max_v,
    num_partitions,
    criteria,
  }
}

///|
pub fn[T] KllItemsSketch::iter_weighted(
  self : KllItemsSketch[T],
) -> Array[(T, Int64)] {
  if self.is_empty() {
    return []
  }
  let out : Array[(T, Int64)] = []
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
pub fn[T : Compare] KllItemsSketch::get_sorted_view(
  self : KllItemsSketch[T],
) -> (Array[T], Array[Int64]) raise KllError {
  self.ensure_sorted_view()
  (self.sv_quantiles.copy(), self.sv_cum_weights.copy())
}

///|
pub fn[T : Show] KllItemsSketch::summary(
  self : KllItemsSketch[T],
  with_levels~ : Bool = false,
) -> String {
  let sb = StringBuilder()
  sb.write_string("### KllItemsSketch Summary:\n")
  sb.write_string("   K               : \{self.k}\n")
  sb.write_string("   Dynamic min K   : \{self.min_k}\n")
  sb.write_string("   M               : \{self.m}\n")
  sb.write_string("   N               : \{self.n}\n")
  sb.write_string(
    "   Epsilon         : \{self.get_normalized_rank_error(false)}\n",
  )
  sb.write_string(
    "   Epsilon PMF     : \{self.get_normalized_rank_error(true)}\n",
  )
  sb.write_string("   Empty           : \{self.is_empty()}\n")
  sb.write_string("   Estimation Mode : \{self.is_estimation_mode()}\n")
  sb.write_string("   Levels          : \{self.get_num_levels()}\n")
  sb.write_string("   Level 0 Sorted  : \{self.is_level_zero_sorted}\n")
  sb.write_string("   Retained Items  : \{self.get_num_retained()}\n")
  match (self.min_item, self.max_item) {
    (Some(mn), Some(mx)) => {
      sb.write_string("   Min Item        : \{mn}\n")
      sb.write_string("   Max Item        : \{mx}\n")
    }
    _ => {
      sb.write_string("   Min Item        : None\n")
      sb.write_string("   Max Item        : None\n")
    }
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
/// Encodes a `String` as UTF-8 `Bytes` for use with `KllItemsSketch::to_bytes_with`.
pub fn encode_string_utf8(s : String) -> Bytes {
  @utf8.encode(s)
}

///|
/// Decodes UTF-8 `Bytes` into a `String` for use with `KllItemsSketch::from_bytes_with`.
/// Raises `KllError::CorruptImage` if the bytes are not valid UTF-8.
pub fn decode_string_utf8(bytes : Bytes) -> String raise KllError {
  @utf8.decode(bytes) catch {
    _ => raise KllError::CorruptImage("Invalid UTF-8 bytes in KllItemsSketch")
  }
}

///|
fn write_length_prefixed_item(
  buf : FixedArray[Byte],
  offset : Int32,
  payload : Bytes,
) -> Int32 {
  let payload_len = payload.length()
  push_i32_le(buf, offset, payload_len)
  let mut pos = offset + 4
  for i = 0; i < payload_len; i = i + 1 {
    buf[pos] = payload[i]
    pos = pos + 1
  }
  pos
}

///|
fn[T] read_length_prefixed_item(
  bytes : Bytes,
  offset : Int32,
  decode : (Bytes) -> T raise KllError,
) -> (T, Int32) raise KllError {
  let len = bytes.length()
  if offset < 0 || len - offset < 4 {
    raise KllError::CorruptImage(
      "KllItemsSketch image truncated while reading item length at offset \{offset}",
    )
  }
  let item_len = read_i32_le(bytes, offset)
  let data_start = offset + 4
  if item_len < 0 || item_len > len - data_start {
    raise KllError::CorruptImage(
      "KllItemsSketch invalid item length \{item_len} at offset \{offset}",
    )
  }
  let slice = FixedArray::makei(item_len, fn(i) { bytes[data_start + i] })
  let item = decode(Bytes::from_array(slice))
  (item, data_start + item_len)
}

///|
/// Serializes this `KllItemsSketch[T]` into compact little-endian binary format using `encode`
/// to serialize each item into length-prefixed (`u32_le`) byte payloads.
///
/// Follows the Apache DataSketches KLL compact preamble layout (`preInts = 2, serVer = 1` for empty,
/// `preInts = 2, serVer = 2` for single-item, `preInts = 5, serVer = 1` for multi-item).
pub fn[T] KllItemsSketch::to_bytes_with(
  self : KllItemsSketch[T],
  encode : (T) -> Bytes,
) -> Bytes {
  let flags = (if self.is_empty() { EMPTY_BIT_MASK } else { 0 }) |
    (if self.is_level_zero_sorted { LEVEL_ZERO_SORTED_BIT_MASK } else { 0 }) |
    (if self.n == 1L { SINGLE_ITEM_BIT_MASK } else { 0 })

  if self.n == 0L {
    let buf = FixedArray::make(DATA_START_SINGLE_ITEM, b'\x00')
    push_u8(buf, 0, PREAMBLE_INTS_EMPTY_SINGLE)
    push_u8(buf, 1, SERIAL_VERSION_EMPTY_FULL)
    push_u8(buf, 2, KLL_FAMILY_ID)
    push_u8(buf, 3, flags)
    push_u16_le(buf, 4, self.k)
    push_u8(buf, 6, self.m)
    return Bytes::from_array(buf)
  }

  if self.n == 1L {
    let payload = encode(self.items[self.levels[0]])
    let buf = FixedArray::make(
      DATA_START_SINGLE_ITEM + 4 + payload.length(),
      b'\x00',
    )
    push_u8(buf, 0, PREAMBLE_INTS_EMPTY_SINGLE)
    push_u8(buf, 1, SERIAL_VERSION_SINGLE)
    push_u8(buf, 2, KLL_FAMILY_ID)
    push_u8(buf, 3, flags)
    push_u16_le(buf, 4, self.k)
    push_u8(buf, 6, self.m)
    let _ = write_length_prefixed_item(buf, DATA_START_SINGLE_ITEM, payload)
    return Bytes::from_array(buf)
  }

  let num_levels = self.get_num_levels()
  let start = self.levels[0]
  let end = self.levels[num_levels]
  let retained = end - start

  let min_payload = match self.min_item {
    Some(v) => encode(v)
    None => encode(self.items[start])
  }
  let max_payload = match self.max_item {
    Some(v) => encode(v)
    None => encode(self.items[start])
  }
  let item_payloads = Array::makei(retained, fn(i) {
    encode(self.items[start + i])
  })

  let mut total_bytes = DATA_START_FULL +
    num_levels * 4 +
    4 +
    min_payload.length() +
    4 +
    max_payload.length()
  for p in item_payloads {
    total_bytes = total_bytes + 4 + p.length()
  }

  let buf = FixedArray::make(total_bytes, b'\x00')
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
  offset = write_length_prefixed_item(buf, offset, min_payload)
  offset = write_length_prefixed_item(buf, offset, max_payload)
  for p in item_payloads {
    offset = write_length_prefixed_item(buf, offset, p)
  }
  Bytes::from_array(buf)
}

///|
/// Deserializes a `KllItemsSketch[T]` from compact binary format produced by `to_bytes_with`,
/// using `decode` to reconstruct each item from its payload bytes.
///
/// Validates preamble fields, flag consistency, level monotonicity, `n`/weight equality,
/// item payload bounds, `[min_item, max_item]` containment, level sortedness, and exact byte length.
pub fn[T : Compare] KllItemsSketch::from_bytes_with(
  bytes : Bytes,
  decode : (Bytes) -> T raise KllError,
) -> KllItemsSketch[T] raise KllError {
  let len = bytes.length()
  if len < DATA_START_SINGLE_ITEM {
    raise KllError::CorruptImage(
      "KllItemsSketch image must be at least 8 bytes, got \{len}",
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

  if pre_ints == PREAMBLE_INTS_EMPTY_SINGLE &&
    ser_ver == SERIAL_VERSION_EMPTY_FULL {
    if !empty_flag {
      raise KllError::CorruptImage(
        "Compact empty KllItemsSketch must have EMPTY flag set",
      )
    }
    if single_item_flag {
      raise KllError::CorruptImage(
        "Compact empty KllItemsSketch must not have SINGLE_ITEM flag set",
      )
    }
    if len != DATA_START_SINGLE_ITEM {
      raise KllError::CorruptImage(
        "Compact empty KllItemsSketch must be exactly 8 bytes, got \{len}",
      )
    }
    return {
      k,
      m,
      n: 0L,
      min_k: k,
      is_level_zero_sorted: level0_sorted_flag,
      min_item: None,
      max_item: None,
      levels: [k, k],
      items: [],
      rng_state: DEFAULT_RNG_SEED,
      sv_valid: false,
      sv_quantiles: [],
      sv_cum_weights: [],
    }
  }

  if pre_ints == PREAMBLE_INTS_EMPTY_SINGLE && ser_ver == SERIAL_VERSION_SINGLE {
    if empty_flag {
      raise KllError::CorruptImage(
        "Compact single-item KllItemsSketch must not have EMPTY flag set",
      )
    }
    if !single_item_flag {
      raise KllError::CorruptImage(
        "Compact single-item KllItemsSketch must have SINGLE_ITEM flag set",
      )
    }
    let (item, next_off) = read_length_prefixed_item(
      bytes,
      DATA_START_SINGLE_ITEM,
      decode,
    )
    if next_off != len {
      raise KllError::CorruptImage(
        "Compact single-item KllItemsSketch has \{len - next_off} trailing bytes",
      )
    }
    let items = Array::make(k, item)
    return {
      k,
      m,
      n: 1L,
      min_k: k,
      is_level_zero_sorted: level0_sorted_flag,
      min_item: Some(item),
      max_item: Some(item),
      levels: [k - 1, k],
      items,
      rng_state: DEFAULT_RNG_SEED,
      sv_valid: false,
      sv_quantiles: [],
      sv_cum_weights: [],
    }
  }

  if pre_ints != PREAMBLE_INTS_FULL || ser_ver != SERIAL_VERSION_EMPTY_FULL {
    raise KllError::CorruptImage(
      "Invalid KllItemsSketch preamble: preInts=\{pre_ints}, serVer=\{ser_ver}",
    )
  }
  if empty_flag {
    raise KllError::CorruptImage(
      "Compact full KllItemsSketch must not have EMPTY flag set",
    )
  }
  if len < DATA_START_FULL {
    raise KllError::CorruptImage(
      "Compact full KllItemsSketch preamble truncated: got \{len} bytes",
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
      "KllItemsSketch image truncated inside levels array",
    )
  }
  let levels = Array::make(num_levels + 1, 0)
  for i = 0; i < num_levels; i = i + 1 {
    levels[i] = read_i32_le(bytes, DATA_START_FULL + i * 4)
  }
  let capacity = compute_total_item_capacity(k, m, num_levels)
  levels[num_levels] = capacity

  if levels[0] < 0 {
    raise KllError::CorruptImage(
      "Invalid levels array: levels[0] = \{levels[0]} is negative",
    )
  }
  for i = 0; i < num_levels; i = i + 1 {
    if levels[i] > levels[i + 1] {
      raise KllError::CorruptImage(
        "Invalid levels array: levels[\{i}] > levels[\{i + 1}]",
      )
    }
  }
  let free_space = levels[0]
  let retained = capacity - free_space
  if retained == 0 {
    raise KllError::CorruptImage(
      "Invalid compact full KllItemsSketch: retains 0 items",
    )
  }
  if n < 0L || n < retained.to_int64() {
    raise KllError::CorruptImage(
      "Invalid n (\{n}): must be >= retained items (\{retained})",
    )
  }
  if !weights_match_n(levels, num_levels, n) {
    raise KllError::CorruptImage(
      "Invalid n (\{n}): does not equal total weight of retained items",
    )
  }
  if single_item_flag && n != 1L {
    raise KllError::CorruptImage(
      "Compact full KllItemsSketch has SINGLE_ITEM flag set with n=\{n}",
    )
  }

  let (min_item, off1) = read_length_prefixed_item(bytes, levels_end, decode)
  let (max_item, off2) = read_length_prefixed_item(bytes, off1, decode)
  if min_item > max_item {
    raise KllError::CorruptImage(
      "Compact full KllItemsSketch has minItem > maxItem",
    )
  }
  if n == 1L && min_item.compare(max_item) != 0 {
    raise KllError::CorruptImage(
      "Compact full KllItemsSketch with n=1 must have minItem == maxItem",
    )
  }

  let items = Array::make(capacity, min_item)
  let mut offset = off2
  for i = 0; i < retained; i = i + 1 {
    let (v, next_off) = read_length_prefixed_item(bytes, offset, decode)
    if v < min_item || v > max_item {
      raise KllError::CorruptImage(
        "Compact full KllItemsSketch item outside [minItem, maxItem]",
      )
    }
    items[free_space + i] = v
    offset = next_off
  }
  if offset != len {
    raise KllError::CorruptImage(
      "Compact full KllItemsSketch has \{len - offset} trailing bytes",
    )
  }

  let check_start_lvl = if level0_sorted_flag { 0 } else { 1 }
  for lvl = check_start_lvl; lvl < num_levels; lvl = lvl + 1 {
    let beg = levels[lvl]
    let end = levels[lvl + 1]
    for i = beg + 1; i < end; i = i + 1 {
      if items[i] < items[i - 1] {
        raise KllError::CorruptImage(
          "Compact full KllItemsSketch level \{lvl} is not sorted",
        )
      }
    }
  }

  {
    k,
    m,
    n,
    min_k,
    is_level_zero_sorted: level0_sorted_flag,
    min_item: Some(min_item),
    max_item: Some(max_item),
    levels,
    items,
    rng_state: DEFAULT_RNG_SEED,
    sv_valid: false,
    sv_quantiles: [],
    sv_cum_weights: [],
  }
}
