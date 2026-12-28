///|
/// Generic KLL core algorithms shared across `KllDoublesSketch`, `KllFloatsSketch`,
/// `KllLongsSketch`, and `KllItemsSketch[T]`.
///
/// Using an explicit `less_fn : (T, T) -> Bool` comparator allows floating-point
/// sketches to preserve exact IEEE-754 `-0.0 < +0.0` sort ordering while generic
/// sketches reuse the exact same compaction, merge, and sorted-view machinery.

///|
fn[T] sort_range_by(
  arr : Array[T],
  start : Int32,
  end : Int32,
  less_fn : (T, T) -> Bool,
) -> Unit {
  let n = end - start
  if n <= 1 {
    return
  }
  if n <= 24 {
    for i = start + 1; i < end; i = i + 1 {
      let key = arr[i]
      let mut j = i - 1
      while j >= start && less_fn(key, arr[j]) {
        arr[j + 1] = arr[j]
        j = j - 1
      }
      arr[j + 1] = key
    }
    return
  }
  // In-place heapsort on [start, end) for guaranteed O(n log n) worst-case
  let mut root = n / 2 - 1
  while root >= 0 {
    sift_down_by(arr, start, root, n, less_fn)
    root = root - 1
  }
  let mut heap_size = n - 1
  while heap_size > 0 {
    let tmp = arr[start]
    arr[start] = arr[start + heap_size]
    arr[start + heap_size] = tmp
    sift_down_by(arr, start, 0, heap_size, less_fn)
    heap_size = heap_size - 1
  }
}

///|
fn[T] sift_down_by(
  arr : Array[T],
  base : Int32,
  start_root : Int32,
  count : Int32,
  less_fn : (T, T) -> Bool,
) -> Unit {
  let mut root = start_root
  while root * 2 + 1 < count {
    let left = root * 2 + 1
    let mut swap_idx = root
    if less_fn(arr[base + swap_idx], arr[base + left]) {
      swap_idx = left
    }
    if left + 1 < count && less_fn(arr[base + swap_idx], arr[base + left + 1]) {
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
fn[T] randomly_halve_down(
  buf : Array[T],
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
fn[T] randomly_halve_up(
  buf : Array[T],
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
fn[T] merge_sorted_by(
  buf_a : Array[T],
  start_a : Int32,
  len_a : Int32,
  buf_b : Array[T],
  start_b : Int32,
  len_b : Int32,
  buf_c : Array[T],
  start_c : Int32,
  less_fn : (T, T) -> Bool,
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
    } else if b == lim_b || less_fn(buf_a[a], buf_b[b]) {
      buf_c[c] = buf_a[a]
      a = a + 1
    } else {
      buf_c[c] = buf_b[b]
      b = b + 1
    }
  }
}

///|
fn[T] populate_work_arrays_by(
  workbuf : Array[T],
  worklevels : Array[Int32],
  provisional_num_levels : Int32,
  my_num_levels : Int32,
  my_levels : Array[Int32],
  my_items : Array[T],
  other_num_levels : Int32,
  other_levels : Array[Int32],
  other_items : Array[T],
  less_fn : (T, T) -> Bool,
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
      merge_sorted_by(
        my_items,
        my_levels[lvl],
        self_pop,
        other_items,
        other_levels[lvl],
        other_pop,
        workbuf,
        dst_start,
        less_fn,
      )
    }
  }
}

///|
fn[T] general_compress_by(
  k : Int32,
  m : Int32,
  num_levels_in : Int32,
  in_buf : Array[T],
  in_levels : Array[Int32],
  out_buf : Array[T],
  out_levels : Array[Int32],
  is_level_zero_sorted : Bool,
  rng_state_in : UInt64,
  sort_less_fn : (T, T) -> Bool,
  merge_less_fn : (T, T) -> Bool,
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
        sort_range_by(in_buf, adj_beg, adj_beg + adj_pop, sort_less_fn)
      }

      if pop_above == 0 {
        let (bit, next_s) = next_rng_bit(rng_state)
        rng_state = next_s
        randomly_halve_up(in_buf, adj_beg, adj_pop, bit)
      } else {
        let (bit, next_s) = next_rng_bit(rng_state)
        rng_state = next_s
        randomly_halve_down(in_buf, adj_beg, adj_pop, bit)
        merge_sorted_by(
          in_buf,
          adj_beg,
          half_adj_pop,
          in_buf,
          raw_lim,
          pop_above,
          in_buf,
          adj_beg + half_adj_pop,
          merge_less_fn,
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
fn[T] blocky_tandem_merge_sort_by(
  quantiles : Array[T],
  weights : Array[Int64],
  levels : Array[Int32],
  num_levels : Int32,
  less_fn : (T, T) -> Bool,
) -> Unit {
  if num_levels <= 1 {
    return
  }
  let quantiles_tmp = quantiles.copy()
  let weights_tmp = weights.copy()
  blocky_tandem_merge_sort_rec_by(
    quantiles_tmp, weights_tmp, quantiles, weights, levels, 0, num_levels, less_fn,
  )
}

///|
fn[T] blocky_tandem_merge_sort_rec_by(
  q_src : Array[T],
  w_src : Array[Int64],
  q_dst : Array[T],
  w_dst : Array[Int64],
  levels : Array[Int32],
  starting_level : Int32,
  num_levels : Int32,
  less_fn : (T, T) -> Bool,
) -> Unit {
  if num_levels == 1 {
    return
  }
  let num_levels1 = num_levels / 2
  let num_levels2 = num_levels - num_levels1
  let starting_level1 = starting_level
  let starting_level2 = starting_level + num_levels1
  blocky_tandem_merge_sort_rec_by(
    q_dst, w_dst, q_src, w_src, levels, starting_level1, num_levels1, less_fn,
  )
  blocky_tandem_merge_sort_rec_by(
    q_dst, w_dst, q_src, w_src, levels, starting_level2, num_levels2, less_fn,
  )
  tandem_merge_by(
    q_src, w_src, q_dst, w_dst, levels, starting_level1, num_levels1, starting_level2,
    num_levels2, less_fn,
  )
}

///|
fn[T] tandem_merge_by(
  q_src : Array[T],
  w_src : Array[Int64],
  q_dst : Array[T],
  w_dst : Array[Int64],
  level_starts : Array[Int32],
  starting_level1 : Int32,
  num_levels1 : Int32,
  starting_level2 : Int32,
  num_levels2 : Int32,
  less_fn : (T, T) -> Bool,
) -> Unit {
  let from1 = level_starts[starting_level1]
  let to1 = level_starts[starting_level1 + num_levels1]
  let from2 = level_starts[starting_level2]
  let to2 = level_starts[starting_level2 + num_levels2]
  let mut i1 = from1
  let mut i2 = from2
  let mut dst = from1
  while i1 < to1 && i2 < to2 {
    if less_fn(q_src[i1], q_src[i2]) {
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
fn[T] include_min_max_by(
  quantiles_in : Array[T],
  cum_weights_in : Array[Int64],
  max_item : T,
  min_item : T,
  not_eq_fn : (T, T) -> Bool,
) -> (Array[T], Array[Int64]) {
  let len_in = cum_weights_in.length()
  let adj_low = not_eq_fn(quantiles_in[0], min_item)
  let adj_high = not_eq_fn(quantiles_in[len_in - 1], max_item)
  if !adj_low && !adj_high {
    return (quantiles_in, cum_weights_in)
  }
  let adj_len = len_in +
    (if adj_low { 1 } else { 0 }) +
    (if adj_high { 1 } else { 0 })
  let adj_q = Array::make(adj_len, min_item)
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

///|
/// Generic inequality search (`LE` for Inclusive, `LT` for Exclusive) over a sorted array.
fn[T] search_le_by(arr : Array[T], v : T, less_fn : (T, T) -> Bool) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if !less_fn(v, arr[lo]) {
          lo
        } else {
          -1
        }
      } else if !less_fn(v, arr[hi]) {
        hi
      } else if !less_fn(v, arr[lo]) {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if less_fn(v, arr[mid]) {
      hi = mid
    } else if !less_fn(v, arr[mid + 1]) {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
fn[T] search_lt_by(arr : Array[T], v : T, less_fn : (T, T) -> Bool) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if less_fn(arr[lo], v) {
          lo
        } else {
          -1
        }
      } else if less_fn(arr[hi], v) {
        hi
      } else if less_fn(arr[lo], v) {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if !less_fn(arr[mid], v) {
      hi = mid
    } else if less_fn(arr[mid + 1], v) {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
/// Builds a sorted view `(quantiles, cumulative_weights)` from level-partitioned sketch storage.
/// Assumes level 0 is already sorted.
fn[T] build_sorted_view_by(
  items : Array[T],
  levels : Array[Int32],
  num_levels : Int32,
  min_item : T,
  max_item : T,
  less_fn : (T, T) -> Bool,
  not_eq_fn : (T, T) -> Bool,
) -> (Array[T], Array[Int64]) {
  let offset = levels[0]
  let num_items = levels[num_levels] - offset
  let quantiles = Array::make(num_items, min_item)
  let weights = Array::make(num_items, 0L)
  let my_levels = Array::make(num_levels + 1, 0)
  for i = 0; i < num_items; i = i + 1 {
    quantiles[i] = items[offset + i]
  }
  let mut dst_level = 0
  let mut weight = 1L
  for src_level = 0; src_level < num_levels; src_level = src_level + 1 {
    let from_idx = levels[src_level] - offset
    let to_idx = levels[src_level + 1] - offset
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
  blocky_tandem_merge_sort_by(quantiles, weights, my_levels, dst_level, less_fn)
  let _ = convert_to_cumulative(weights)
  include_min_max_by(quantiles, weights, max_item, min_item, not_eq_fn)
}

///|
fn[T] sv_get_quantile(
  quantiles : Array[T],
  cum_weights : Array[Int64],
  n : Int64,
  rank : Double,
  criteria : SearchCriteria,
) -> T raise KllError {
  check_normalized_rank(rank)
  let natural_rank = get_natural_rank(rank, n, criteria)
  let idx = match criteria {
    Inclusive => search_cum_weights_ge(cum_weights, natural_rank)
    Exclusive => search_cum_weights_gt(cum_weights, natural_rank)
  }
  if idx == -1 {
    quantiles[quantiles.length() - 1]
  } else {
    quantiles[idx]
  }
}

///|
fn[T] sv_get_quantiles(
  quantiles : Array[T],
  cum_weights : Array[Int64],
  n : Int64,
  ranks : Array[Double],
  criteria : SearchCriteria,
) -> Array[T] raise KllError {
  if ranks.length() == 0 {
    return []
  }
  let out = Array::make(ranks.length(), quantiles[0])
  for i = 0; i < ranks.length(); i = i + 1 {
    out[i] = sv_get_quantile(quantiles, cum_weights, n, ranks[i], criteria)
  }
  out
}

///|
fn[T] sv_get_rank_by(
  quantiles : Array[T],
  cum_weights : Array[Int64],
  n : Int64,
  value : T,
  criteria : SearchCriteria,
  less_fn : (T, T) -> Bool,
) -> Double {
  let idx = match criteria {
    Inclusive => search_le_by(quantiles, value, less_fn)
    Exclusive => search_lt_by(quantiles, value, less_fn)
  }
  if idx == -1 {
    0.0
  } else {
    cum_weights[idx].to_double() / n.to_double()
  }
}

///|
fn[T] sv_get_cdf_by(
  quantiles : Array[T],
  cum_weights : Array[Int64],
  n : Int64,
  split_points : Array[T],
  criteria : SearchCriteria,
  less_fn : (T, T) -> Bool,
) -> Array[Double] {
  let m = split_points.length()
  let buckets = Array::make(m + 1, 0.0)
  for i = 0; i < m; i = i + 1 {
    buckets[i] = sv_get_rank_by(
      quantiles,
      cum_weights,
      n,
      split_points[i],
      criteria,
      less_fn,
    )
  }
  buckets[m] = 1.0
  buckets
}

///|
fn cdf_to_pmf(buckets : Array[Double]) -> Array[Double] {
  let len = buckets.length()
  for i = len - 1; i >= 1; i = i - 1 {
    buckets[i] = buckets[i] - buckets[i - 1]
  }
  buckets
}
