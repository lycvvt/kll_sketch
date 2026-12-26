///|
pub const DEFAULT_K : Int32 = 200

///|
pub const MIN_K : Int32 = 8

///|
pub const MAX_K : Int32 = 65535

///|
pub const DEFAULT_M : Int32 = 8

///|
const MAX_NUM_LEVELS : Int32 = 61

///|
const EPS_DELTA_THRESHOLD : Double = 1.0e-6

///|
const MIN_EPS : Double = 4.7634e-5

///|
const PMF_COEF : Double = 2.446

///|
const PMF_EXP : Double = 0.9433

///|
const CDF_COEF : Double = 2.296

///|
const CDF_EXP : Double = 0.9723

///|
const TAIL_ROUNDING_FACTOR : Double = 1.0e7

///|
/// Exact powers of 3 from 3^0 to 3^30.
let powers_of_three : FixedArray[Int64] = [
  1L, 3L, 9L, 27L, 81L, 243L, 729L, 2187L, 6561L, 19683L, 59049L, 177147L, 531441L,
  1594323L, 4782969L, 14348907L, 43046721L, 129140163L, 387420489L, 1162261467L,
  3486784401L, 10460353203L, 31381059609L, 94143178827L, 282429536481L, 847288609443L,
  2541865828329L, 7625597484987L, 22876792454961L, 68630377364883L, 205891132094649L,
]

///|
/// Lightweight xorshift64* PRNG for unbiased coin flips during KLL compaction.
const DEFAULT_RNG_SEED : UInt64 = 0x9e3779b97f4a7c15UL

///|
fn next_rng_bit(state : UInt64) -> (Int32, UInt64) {
  let mut x = if state == 0UL { DEFAULT_RNG_SEED } else { state }
  x = x ^ (x >> 12)
  x = x ^ (x << 25)
  x = x ^ (x >> 27)
  let mixed = x * 0x2545F4914F6CDD1DUL
  (((mixed >> 63) & 1UL).to_int(), x)
}

///|
fn check_k(k : Int32) -> Unit raise KllError {
  if k < MIN_K || k > MAX_K {
    raise KllError::InvalidK(k)
  }
}

///|
fn check_m(m : Int32) -> Unit raise KllError {
  if m != DEFAULT_M {
    raise KllError::InvalidM(m)
  }
}

///|
fn check_n_increase(current_n : Int64, increase : Int64) -> Unit raise KllError {
  if increase > @int64.MAX_VALUE - current_n {
    raise KllError::CountOverflow(
      "N would exceed Int64 max value: \{current_n} + \{increase}",
    )
  }
}

///|
fn int_cap_aux_aux(k : Int64, depth : Int32) -> Int64 {
  let twok = k << 1
  let tmp = (twok << depth) / powers_of_three[depth]
  (tmp + 1L) >> 1
}

///|
fn int_cap_aux(k : Int32, depth : Int32) -> Int64 {
  if depth <= 30 {
    int_cap_aux_aux(k.to_int64(), depth)
  } else if depth <= 60 {
    let half = depth / 2
    let rest = depth - half
    let tmp = int_cap_aux_aux(k.to_int64(), half)
    int_cap_aux_aux(tmp, rest)
  } else {
    0L
  }
}

///|
fn level_capacity(
  k : Int32,
  num_levels : Int32,
  level : Int32,
  m : Int32,
) -> Int32 {
  let depth = num_levels - level - 1
  let cap = int_cap_aux(k, depth).to_int()
  if cap < m {
    m
  } else {
    cap
  }
}

///|
fn compute_total_item_capacity(
  k : Int32,
  m : Int32,
  num_levels : Int32,
) -> Int32 {
  let mut total = 0
  for level = 0; level < num_levels; level = level + 1 {
    total = total + level_capacity(k, num_levels, level, m)
  }
  total
}

///|
fn current_level_size(
  level : Int32,
  num_levels : Int32,
  levels : Array[Int32],
) -> Int32 {
  if level >= num_levels {
    0
  } else {
    levels[level + 1] - levels[level]
  }
}

///|
fn num_retained_above_level_zero(
  num_levels : Int32,
  levels : Array[Int32],
) -> Int32 {
  levels[num_levels] - levels[1]
}

///|
fn find_level_to_compact(
  k : Int32,
  m : Int32,
  num_levels : Int32,
  levels : Array[Int32],
) -> Int32 {
  let mut level = 0
  while level < num_levels {
    let pop = levels[level + 1] - levels[level]
    let cap = level_capacity(k, num_levels, level, m)
    if pop >= cap {
      return level
    }
    level = level + 1
  }
  num_levels - 1
}

///|
fn ub_on_num_levels(n : Int64) -> Int32 {
  if n <= 0L {
    1
  } else {
    64 - n.clz()
  }
}

///|
fn create_levels_array_for_weight(
  weight : Int64,
) -> Array[Int32] raise KllError {
  let num_levels = 64 - weight.clz()
  if num_levels > MAX_NUM_LEVELS {
    raise KllError::InvalidArgument("Weight must not exceed 2^61 - 1")
  }
  let levels = Array::make(num_levels + 1, 0)
  let mut idx = 0
  levels[0] = 0
  for level = 0; level < num_levels; level = level + 1 {
    let bit = ((weight >> level) & 1L).to_int()
    idx = idx + bit
    levels[level + 1] = idx
  }
  levels
}

///|
fn convert_to_cumulative(weights : Array[Int64]) -> Int64 {
  let mut subtotal = 0L
  for i = 0; i < weights.length(); i = i + 1 {
    subtotal = subtotal + weights[i]
    weights[i] = subtotal
  }
  subtotal
}

///|
/// Overflow-safe check that the sum of level weights equals `n` (matching DataSketches `weightsMatchN`).
fn weights_match_n(
  levels : Array[Int32],
  num_levels : Int32,
  n : Int64,
) -> Bool {
  if n < 0L {
    return false
  }
  let mut remaining = n
  for level = 0; level < num_levels; level = level + 1 {
    let size = (levels[level + 1] - levels[level]).to_int64()
    if size == 0L {
      continue
    }
    if level >= 63 || size > remaining >> level {
      return false
    }
    remaining = remaining - (size << level)
  }
  remaining == 0L
}

///|
/// Returns `num_intervals + 1` equally spaced normalized ranks in `[0.0, 1.0]`.
/// For example, `equally_spaced_ranks(4)` returns `[0.0, 0.25, 0.5, 0.75, 1.0]`.
pub fn equally_spaced_ranks(
  num_intervals : Int32,
) -> Array[Double] raise KllError {
  if num_intervals < 1 {
    raise KllError::InvalidArgument(
      "num_intervals must be >= 1, got \{num_intervals}",
    )
  }
  let out = Array::make(num_intervals + 1, 0.0)
  out[0] = 0.0
  out[num_intervals] = 1.0
  let delta = 1.0 / num_intervals.to_double()
  for i = 1; i < num_intervals; i = i + 1 {
    out[i] = i.to_double() * delta
  }
  out
}

///|
/// Returns `num_points` evenly spaced `Double` values between `value1` and `value2` inclusive (`num_points >= 2`).
pub fn evenly_spaced_doubles(
  value1 : Double,
  value2 : Double,
  num_points : Int32,
) -> Array[Double] raise KllError {
  if num_points < 2 {
    raise KllError::InvalidArgument(
      "num_points must be >= 2, got \{num_points}",
    )
  }
  if value1.is_nan() ||
    value2.is_nan() ||
    value1.is_inf() ||
    value2.is_inf() ||
    !(value1 < value2) {
    raise KllError::InvalidArgument(
      "Endpoints must be finite with value1 < value2",
    )
  }
  let out = Array::make(num_points, 0.0)
  out[0] = value1
  out[num_points - 1] = value2
  if num_points == 2 {
    return out
  }
  let delta = (value2 - value1) / (num_points - 1).to_double()
  for i = 1; i < num_points - 1; i = i + 1 {
    out[i] = i.to_double() * delta + value1
  }
  out
}

///|
/// Returns `num_points` evenly spaced `Float` values between `value1` and `value2` inclusive (`num_points >= 2`).
pub fn evenly_spaced_floats(
  value1 : Float,
  value2 : Float,
  num_points : Int32,
) -> Array[Float] raise KllError {
  if num_points < 2 {
    raise KllError::InvalidArgument(
      "num_points must be >= 2, got \{num_points}",
    )
  }
  if value1.is_nan() ||
    value2.is_nan() ||
    value1.is_inf() ||
    value2.is_inf() ||
    !(value1 < value2) {
    raise KllError::InvalidArgument(
      "Endpoints must be finite with value1 < value2",
    )
  }
  let out = Array::make(num_points, (0.0 : Float))
  out[0] = value1
  out[num_points - 1] = value2
  if num_points == 2 {
    return out
  }
  let delta = (value2 - value1) / Float::from_int(num_points - 1)
  for i = 1; i < num_points - 1; i = i + 1 {
    out[i] = Float::from_int(i) * delta + value1
  }
  out
}

///|
/// Returns `num_points` logarithmically spaced `Double` values between positive `value1` and `value2` inclusive.
pub fn evenly_log_spaced(
  value1 : Double,
  value2 : Double,
  num_points : Int32,
) -> Array[Double] raise KllError {
  if num_points < 2 {
    raise KllError::InvalidArgument(
      "num_points must be >= 2, got \{num_points}",
    )
  }
  if value1.is_nan() ||
    value2.is_nan() ||
    value1.is_inf() ||
    value2.is_inf() ||
    value1 <= 0.0 ||
    value2 <= 0.0 ||
    !(value1 < value2) {
    raise KllError::InvalidArgument(
      "Endpoints must be positive finite values with value1 < value2",
    )
  }
  let log1 = @math.ln(value1)
  let log2 = @math.ln(value2)
  let out = evenly_spaced_doubles(log1, log2, num_points)
  for i = 0; i < num_points; i = i + 1 {
    out[i] = @math.exp(out[i])
  }
  out[0] = value1
  out[num_points - 1] = value2
  out
}

///|
/// Returns the approximate normalized rank error (99% confidence) for a given `k`.
///
/// - If `pmf` is `true`, returns the double-sided error bound for `get_pmf`.
/// - If `pmf` is `false`, returns the single-sided error bound for `get_rank`, `get_quantile`, and `get_cdf`.
pub fn get_normalized_rank_error(k : Int32, pmf : Bool) -> Double {
  if pmf {
    PMF_COEF / @math.pow(k.to_double(), PMF_EXP)
  } else {
    CDF_COEF / @math.pow(k.to_double(), CDF_EXP)
  }
}

///|
/// Computes the upper bound on compact serialized byte size for a KLL sketch with
/// parameters `k`, stream length `n`, and fixed item width `item_bytes` (4 for Float, 8 for Double/Int64).
fn max_compact_serialized_size_bytes(
  k : Int32,
  n : Int64,
  item_bytes : Int32,
) -> Int32 raise KllError {
  check_k(k)
  if n < 0L {
    raise KllError::InvalidArgument("Stream length n must be >= 0, got \{n}")
  }
  if n == 0L {
    return DATA_START_SINGLE_ITEM
  }
  if n == 1L {
    return DATA_START_SINGLE_ITEM + item_bytes
  }
  let mut num_levels = 0
  let mut max_items = 0
  let mut max_n = 0L
  while true {
    num_levels = num_levels + 1
    let mut cum_items = 0
    let mut cum_n = 0L
    let mut saturated = false
    for lvl = 0; lvl < num_levels; lvl = lvl + 1 {
      let items = level_capacity(k, num_levels, lvl, DEFAULT_M)
      cum_items = cum_items + items
      if !saturated {
        let items64 = items.to_int64()
        if lvl >= 63 || items64 > @int64.MAX_VALUE >> lvl {
          cum_n = @int64.MAX_VALUE
          saturated = true
        } else {
          let add = items64 << lvl
          if add > @int64.MAX_VALUE - cum_n {
            cum_n = @int64.MAX_VALUE
            saturated = true
          } else {
            cum_n = cum_n + add
          }
        }
      }
    }
    max_items = cum_items
    max_n = cum_n
    if max_n >= n || num_levels >= MAX_NUM_LEVELS {
      break
    }
  }
  DATA_START_FULL + num_levels * 4 + (max_items + 2) * item_bytes
}

///|
/// Returns the approximate `k` parameter needed to achieve the target normalized rank error `epsilon` in `(0.0, 1.0)`.
pub fn get_k_from_epsilon(epsilon : Double, pmf : Bool) -> Int32 raise KllError {
  if epsilon.is_nan() || epsilon <= 0.0 || epsilon >= 1.0 {
    raise KllError::InvalidArgument(
      "epsilon must be strictly in (0.0, 1.0), got \{epsilon}",
    )
  }
  let eps = if epsilon < MIN_EPS { MIN_EPS } else { epsilon }
  let kdbl = if pmf {
    @math.exp(@math.ln(PMF_COEF / eps) / PMF_EXP)
  } else {
    @math.exp(@math.ln(CDF_COEF / eps) / CDF_EXP)
  }
  let krnd = kdbl.round()
  let del = (krnd - kdbl).abs()
  let k = (if del < EPS_DELTA_THRESHOLD { krnd } else { kdbl.ceil() }).to_int()
  if k < MIN_K {
    MIN_K
  } else if k > MAX_K {
    MAX_K
  } else {
    k
  }
}

///|
fn check_normalized_rank(rank : Double) -> Unit raise KllError {
  if rank.is_nan() || rank < 0.0 || rank > 1.0 {
    raise KllError::InvalidRank(rank)
  }
}

///|
fn get_natural_rank(
  normalized_rank : Double,
  total_n : Int64,
  criteria : SearchCriteria,
) -> Double {
  let mut natural_rank = normalized_rank * total_n.to_double()
  if total_n.to_double() <= TAIL_ROUNDING_FACTOR {
    natural_rank = (natural_rank * TAIL_ROUNDING_FACTOR).round() /
      TAIL_ROUNDING_FACTOR
  }
  match criteria {
    Inclusive => natural_rank.ceil()
    Exclusive => natural_rank.floor()
  }
}

///|
fn double_min(a : Double, b : Double) -> Double {
  if a < b {
    a
  } else if b < a {
    b
  } else if a == 0.0 {
    // IEEE 754: min(-0.0, +0.0) == -0.0
    if a.reinterpret_as_uint64() == 0x8000000000000000UL {
      a
    } else {
      b
    }
  } else {
    a
  }
}

///|
fn double_max(a : Double, b : Double) -> Double {
  if a > b {
    a
  } else if b > a {
    b
  } else if a == 0.0 {
    // IEEE 754: max(-0.0, +0.0) == +0.0
    if a.reinterpret_as_uint64() == 0UL {
      a
    } else {
      b
    }
  } else {
    a
  }
}

///|
fn double_less_for_sort(a : Double, b : Double) -> Bool {
  if a < b {
    true
  } else if a > b {
    false
  } else if a == 0.0 {
    // Sort -0.0 before +0.0
    a.reinterpret_as_uint64() == 0x8000000000000000UL &&
    b.reinterpret_as_uint64() == 0UL
  } else {
    false
  }
}

///|
fn float_min(a : Float, b : Float) -> Float {
  if a < b {
    a
  } else if b < a {
    b
  } else if a == (0.0 : Float) {
    if a.reinterpret_as_uint() == 0x80000000U {
      a
    } else {
      b
    }
  } else {
    a
  }
}

///|
fn float_max(a : Float, b : Float) -> Float {
  if a > b {
    a
  } else if b > a {
    b
  } else if a == (0.0 : Float) {
    if a.reinterpret_as_uint() == 0U {
      a
    } else {
      b
    }
  } else {
    a
  }
}

///|
fn float_less_for_sort(a : Float, b : Float) -> Bool {
  if a < b {
    true
  } else if a > b {
    false
  } else if a == (0.0 : Float) {
    a.reinterpret_as_uint() == 0x80000000U && b.reinterpret_as_uint() == 0U
  } else {
    false
  }
}
