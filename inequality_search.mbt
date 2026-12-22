///|
/// Inequality search over sorted cumulative weights (`Array[Int64]`) with `Double` key.
/// Matches Apache DataSketches `InequalitySearch.GE` and `InequalitySearch.GT`.
fn search_cum_weights_ge(arr : Array[Int64], v : Double) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v <= arr[lo].to_double() {
          lo
        } else {
          -1
        }
      } else if v <= arr[lo].to_double() {
        lo
      } else if v <= arr[hi].to_double() {
        hi
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    let a = arr[mid].to_double()
    let b = arr[mid + 1].to_double()
    if v <= a {
      hi = mid
    } else if b < v {
      lo = mid + 1
    } else {
      return mid + 1
    }
  }
  -1
}

///|
fn search_cum_weights_gt(arr : Array[Int64], v : Double) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v < arr[lo].to_double() {
          lo
        } else {
          -1
        }
      } else if v < arr[lo].to_double() {
        lo
      } else if v < arr[hi].to_double() {
        hi
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    let a = arr[mid].to_double()
    let b = arr[mid + 1].to_double()
    if v < a {
      hi = mid
    } else if b <= v {
      lo = mid + 1
    } else {
      return mid + 1
    }
  }
  -1
}

///|
/// Inequality search over sorted `Array[Double]` for `get_rank` (`LE` for Inclusive, `LT` for Exclusive).
fn search_doubles_le(arr : Array[Double], v : Double) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v >= arr[lo] {
          lo
        } else {
          -1
        }
      } else if v >= arr[hi] {
        hi
      } else if v >= arr[lo] {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if v < arr[mid] {
      hi = mid
    } else if arr[mid + 1] <= v {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
fn search_doubles_lt(arr : Array[Double], v : Double) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v > arr[lo] {
          lo
        } else {
          -1
        }
      } else if v > arr[hi] {
        hi
      } else if v > arr[lo] {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if v <= arr[mid] {
      hi = mid
    } else if arr[mid + 1] < v {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
/// Inequality search over sorted `Array[Float]` for `get_rank`.
fn search_floats_le(arr : Array[Float], v : Float) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v >= arr[lo] {
          lo
        } else {
          -1
        }
      } else if v >= arr[hi] {
        hi
      } else if v >= arr[lo] {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if v < arr[mid] {
      hi = mid
    } else if arr[mid + 1] <= v {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
fn search_floats_lt(arr : Array[Float], v : Float) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v > arr[lo] {
          lo
        } else {
          -1
        }
      } else if v > arr[hi] {
        hi
      } else if v > arr[lo] {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if v <= arr[mid] {
      hi = mid
    } else if arr[mid + 1] < v {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
/// Inequality search over sorted `Array[Int64]` for `get_rank`.
fn search_longs_le(arr : Array[Int64], v : Int64) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v >= arr[lo] {
          lo
        } else {
          -1
        }
      } else if v >= arr[hi] {
        hi
      } else if v >= arr[lo] {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if v < arr[mid] {
      hi = mid
    } else if arr[mid + 1] <= v {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}

///|
fn search_longs_lt(arr : Array[Int64], v : Int64) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v > arr[lo] {
          lo
        } else {
          -1
        }
      } else if v > arr[hi] {
        hi
      } else if v > arr[lo] {
        lo
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    if v <= arr[mid] {
      hi = mid
    } else if arr[mid + 1] < v {
      lo = mid + 1
    } else {
      return mid
    }
  }
  -1
}
